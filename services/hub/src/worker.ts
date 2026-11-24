/**
 * Sviniarski Hub na Cloudflare Workers.
 *
 *  - fetch:     API dla aplikacji (Hono, zob. app.ts),
 *  - Scheduler: jeden Durable Object, który budzi się co SYNC_INTERVAL_SECONDS
 *               (alarm) i synchronizuje urządzenia, a co SAMPLE_INTERVAL_MINUTES
 *               zapisuje odczyty do historii; pilnuje też limitu zapytań do AI,
 *  - scheduled: cron co minutę upewnia się, że alarm Schedulera jest ustawiony
 *               (np. po pierwszym wdrożeniu).
 */
import { DurableObject } from 'cloudflare:workers';
import { createApp, hubFor, type AiLimiter } from './app.ts';
import { log } from './log.ts';
import { sampleAll } from './sampler.ts';
import { runAutomation } from './automations.ts';
import { SyncService } from './sync.ts';

interface Env {
  SCHEDULER: DurableObjectNamespace<Scheduler>;
  [key: string]: unknown;
}

const schedulerOf = (env: Env) => env.SCHEDULER.get(env.SCHEDULER.idFromName('main'));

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

  async alarm() {
    const hub = hubFor(this.env);
    const now = Date.now();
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
