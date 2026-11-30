/**
 * Sviniarski Hub na Cloudflare Workers.
 *
 *  - fetch:     API dla aplikacji (Hono, zob. app.ts),
 *  - Scheduler: jeden Durable Object, który budzi się co SYNC_INTERVAL_SECONDS
 *               (alarm) i synchronizuje urządzenia, a co SAMPLE_INTERVAL_MINUTES
 *               zapisuje odczyty do historii; pilnuje też limitu zapytań do AI,
 *  - Realtime:  Durable Object ze stałymi połączeniami do dostawców, którzy
 *               sami wysyłają zmiany (eWeLink WebSocket) — zmiana z aplikacji
 *               producenta jest u nas po ułamku sekundy,
 *  - scheduled: cron co minutę upewnia się, że alarm Schedulera jest ustawiony
 *               (np. po pierwszym wdrożeniu).
 */
import { DurableObject } from 'cloudflare:workers';
import { createApp, hubFor, type AiLimiter } from './app.ts';
import { log } from './log.ts';
import { sampleAll } from './sampler.ts';
import { runAutomation } from './automations.ts';
import { SyncService } from './sync.ts';
import { EwelinkConnector } from './connectors/ewelink.ts';
import { EwelinkLiveManager, EwelinkLiveSession, type LiveSocket } from './live/ewelink-live.ts';

interface Env {
  SCHEDULER: DurableObjectNamespace<Scheduler>;
  REALTIME: DurableObjectNamespace<Realtime>;
  [key: string]: unknown;
}

const schedulerOf = (env: Env) => env.SCHEDULER.get(env.SCHEDULER.idFromName('main'));
const realtimeOf = (env: Env) => env.REALTIME.get(env.REALTIME.idFromName('main'));

/** Wychodzące połączenie WebSocket z Workera (fetch z nagłówkiem Upgrade). */
async function openSocket(url: string): Promise<LiveSocket> {
  const res = await fetch(url.replace(/^wss:/, 'https:').replace(/^ws:/, 'http:'), {
    headers: { Upgrade: 'websocket' },
    signal: AbortSignal.timeout(15_000),
  });
  const ws = res.webSocket;
  if (!ws) throw new Error(`websocket upgrade failed: ${res.status}`);
  ws.accept();
  return ws as unknown as LiveSocket;
}

/**
 * Stałe połączenia (WebSocket) z dostawcami — dziś eWeLink. Jeden obiekt na
 * cały Hub; co minutę (alarm) sprawdza, czy każde konto eWeLink ma działające
 * połączenie, i otwiera brakujące.
 */
export class Realtime extends DurableObject<Env> {
  private manager: EwelinkLiveManager | null = null;
  private reconciling: Promise<void> | null = null;

  static readonly checkEveryMs = 60_000;

  private managerFor(sync: SyncService) {
    if (this.manager) return this.manager;
    const hub = hubFor(this.env);
    const connector = hub.connectors.ewelink as EwelinkConnector;
    this.manager = new EwelinkLiveManager(
      (integrationId, onClose) =>
        new EwelinkLiveSession(
          integrationId,
          {
            connector,
            tokens: async () => {
              const i = await hub.store!.integration(integrationId);
              if (!i) throw new Error('integration removed');
              return sync.tokensFor(i, i.ciphertext);
            },
            openSocket,
            syncDevices: (devices) => hub.store!.syncDevices({ id: integrationId }, devices),
            patchDevices: (devices) => hub.store!.patchDevices(integrationId, devices),
            log,
          },
          (s) => {
            onClose(s);
            // Ponowienie po przerwie (nie czekamy na najbliższy alarm).
            const wait = this.manager?.nextRetryIn();
            if (wait !== null && wait !== undefined && wait < Realtime.checkEveryMs) {
              setTimeout(() => this.ctx.waitUntil(this.reconcile()), wait + 100);
            }
          },
        ),
    );
    return this.manager;
  }

  /** Wywoływane przez Scheduler i po połączeniu konta eWeLink. */
  async ensure() {
    if ((await this.ctx.storage.getAlarm()) === null) {
      await this.ctx.storage.setAlarm(Date.now() + Realtime.checkEveryMs);
    }
    await this.reconcile();
  }

  async alarm() {
    await this.ctx.storage.setAlarm(Date.now() + Realtime.checkEveryMs);
    await this.reconcile();
  }

  private reconcile(): Promise<void> {
    this.reconciling ??= this.doReconcile().finally(() => {
      this.reconciling = null;
    });
    return this.reconciling;
  }

  private async doReconcile() {
    const hub = hubFor(this.env);
    if (!hub.store || !hub.vault || !hub.connectors.ewelink.isConfigured()) return;
    try {
      const sync = new SyncService(hub.store, hub.vault, hub.connectors, log, (p) => this.ctx.waitUntil(p));
      const ids = (await hub.store.activeIntegrations()).filter((i) => i.provider === 'ewelink').map((i) => i.id);
      const started = this.managerFor(sync).reconcile(ids);
      await Promise.allSettled(started.map((s) => s.start()));
    } catch (e) {
      log.error('realtime reconcile failed', { err: e });
    }
  }
}

export class Scheduler extends DurableObject<Env> {
  private hits = new Map<string, number[]>();

  /** Ustawia alarm, jeśli żaden nie czeka. */
  async ensure() {
    if ((await this.ctx.storage.getAlarm()) === null) {
      await this.ctx.storage.setAlarm(Date.now() + 1000);
    }
  }

  /** Okno przesuwne na klucz (np. użytkownika). */
  async allow(key: string, max: number, windowMs: number) {
    const now = Date.now();
    const recent = (this.hits.get(key) ?? []).filter((t) => now - t < windowMs);
    const ok = recent.length < max;
    if (ok) recent.push(now);
    this.hits.set(key, recent);
    return ok;
  }

  private lastRealtime = 0;

  async alarm() {
    const hub = hubFor(this.env);
    const now = Date.now();
    // Raz na minutę upewniamy się, że połączenia na żywo działają.
    if (now - this.lastRealtime >= Realtime.checkEveryMs) {
      this.lastRealtime = now;
      this.ctx.waitUntil(realtimeOf(this.env).ensure().catch((e) => log.error('realtime ensure failed', { err: e })));
    }
    // Najpierw następny alarm — błąd w tym przebiegu nie zatrzyma harmonogramu.
    await this.ctx.storage.setAlarm(now + hub.config.SYNC_INTERVAL_SECONDS * 1000);
    if (!hub.store || !hub.vault) return;

    // Każdy przebieg robi jedną rzecz, żeby zmieścić się w limitach wywołania.
    const lastSample = (await this.ctx.storage.get<number>('lastSample')) ?? 0;
    const sync = new SyncService(hub.store, hub.vault, hub.connectors, log, (p) => this.ctx.waitUntil(p));
    try {
      if (now - lastSample >= hub.config.SAMPLE_INTERVAL_MINUTES * 60_000) {
        await this.ctx.storage.put('lastSample', now);
        await sampleAll(hub.store, hub.config.SAMPLE_INTERVAL_MINUTES);
      } else {
        await sync.syncAll();
      }
    } catch (e) {
      log.error('scheduler tick failed', { err: e });
    }

    // Automatyzacje: harmonogramy, których pora nadeszła, i zmiany stanu urządzeń.
    try {
      for (const run of await hub.store.claimAutomations()) {
        await runAutomation(run, { store: hub.store, sync, connectors: hub.connectors, log }).catch((e) =>
          log.error('automation failed', { err: e, automation: run.id }),
        );
      }
    } catch (e) {
      log.error('automations tick failed', { err: e });
    }
  }
}

const app = createApp({
  limiter: (env): AiLimiter => {
    const scheduler = schedulerOf(env as unknown as Env);
    return { allow: (key, max, windowMs) => scheduler.allow(key, max, windowMs) };
  },
  realtime: (env) => realtimeOf(env as unknown as Env).ensure(),
});

// Raz na izolat: pierwsze zapytanie też upewnia się, że harmonogram działa
// (nie czekamy na cron, np. tuż po wdrożeniu).
let ensured = false;

export default {
  fetch(request, env, ctx) {
    if (!ensured) {
      ensured = true;
      ctx.waitUntil(schedulerOf(env).ensure().catch((e) => log.error('scheduler ensure failed', { err: e })));
    }
    return app.fetch(request, env, ctx);
  },
  async scheduled(_event, env, ctx) {
    ctx.waitUntil(schedulerOf(env).ensure());
  },
} satisfies ExportedHandler<Env>;
