import { Hono, type Context } from 'hono';
import { cors } from 'hono/cors';
import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { z } from 'zod';

import { corsOriginsOf, parseConfig, type Config } from './config.ts';
import { SuplaConnector } from './connectors/supla.ts';
import { EwelinkConnector } from './connectors/ewelink.ts';
import { HikvisionConnector, ImouConnector } from './connectors/imou.ts';
import type { OAuthTokens, UnifiedDevice } from './connectors/types.ts';
import { DemoConnector, demoDevices } from './connectors/demo.ts';
import { canControl, commandMeta, commandSchema, runCommand } from './commands.ts';
import { createChat, LlmError, type ChatFn } from './assistant/llm.ts';
import { runAssistant } from './assistant/assistant.ts';
import type { Connector, Provider } from './connectors/types.ts';
import { createVault, type Vault } from './crypto.ts';
import { log } from './log.ts';
import { signState, verifyState } from './oauth-state.ts';
import { HttpError, Store } from './store.ts';
import { SyncService } from './sync.ts';
import { demoBackfill } from './sampler.ts';
import { mfaSatisfied, tokenUsedPassword } from './mfa.ts';
import { avatarCandidates, downloadAvatar } from './avatar.ts';

/** Typ obrazu po pierwszych bajtach (JPEG / PNG / WebP); null = to nie obraz. */
export function imageType(b: Uint8Array): string | null {
  if (b.length > 3 && b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff) return 'image/jpeg';
  if (b.length > 8 && b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47) return 'image/png';
  if (b.length > 12 && b[0] === 0x52 && b[1] === 0x49 && b[2] === 0x46 && b[3] === 0x46 && b[8] === 0x57 && b[9] === 0x45) return 'image/webp';
  return null;
}

/**
 * Zależności Huba — budowane raz na izolat z konfiguracji (env), i to
 * leniwie: klient Supabase, sejf i konektory powstają przy pierwszym użyciu.
 * Darmowy plan Workers ma 10 ms procesora na żądanie, więc zapytania, które
 * ich nie potrzebują (np. /health, 404), nie płacą za ich tworzenie.
 */
export class Hub {
  readonly config: Config;
  readonly corsOrigins: string[];
  /** Pełne działanie wymaga Supabase i klucza szyfrowania; bez nich tylko /health. */
  readonly ready: boolean;

  constructor(env: Record<string, unknown>) {
    this.config = parseConfig(env);
    this.corsOrigins = corsOriginsOf(this.config);
    this.ready = Boolean(this.config.SUPABASE_URL && this.config.SUPABASE_SECRET_KEY && this.config.ENCRYPTION_KEY);
  }

  private lazy = new Map<string, unknown>();
  private once<T>(key: string, make: () => T): T {
    if (!this.lazy.has(key)) this.lazy.set(key, make());
    return this.lazy.get(key) as T;
  }

  get supla(): SuplaConnector {
    return this.once('supla', () => new SuplaConnector(this.config));
  }

  get imou(): ImouConnector {
    return this.once('imou', () => new ImouConnector(this.config));
  }

  get connectors(): Record<Provider, Connector> {
    return this.once('connectors', () => ({
      supla: this.supla,
      ewelink: new EwelinkConnector(this.config),
      imou: this.imou,
      hikvision: new HikvisionConnector(),
      demo: new DemoConnector(),
    }));
  }

  get db(): SupabaseClient | null {
    return this.once('db', () =>
      this.ready
        ? createClient(this.config.SUPABASE_URL!, this.config.SUPABASE_SECRET_KEY!, {
            auth: { persistSession: false, autoRefreshToken: false },
          })
        : null,
    );
  }

  get store(): Store | null {
    return this.once('store', () => (this.db ? new Store(this.db) : null));
  }

  get vault(): Vault | null {
    return this.once('vault', () => (this.config.ENCRYPTION_KEY ? createVault(this.config.ENCRYPTION_KEY) : null));
  }

  get chat(): ChatFn | null {
    return this.once('chat', () => createChat(this.config));
  }
}

const cache = new WeakMap<object, Hub>();

export function hubFor(env: object): Hub {
  let hub = cache.get(env);
  if (!hub) {
    hub = new Hub(env as Record<string, unknown>);
    cache.set(env, hub);
  }
  return hub;
}

/** Limit zapytań do AI — wspólny dla wszystkich instancji Huba (Durable Object). */
export interface AiLimiter {
  allow(key: string, max: number, windowMs: number): Promise<boolean>;
}

export interface AppEnv {
  Bindings: Record<string, unknown>;
  Variables: { hub: Hub };
}

export interface AppOptions {
  limiter: (env: Record<string, unknown>) => AiLimiter;
  /** Otwiera brakujące połączenia na żywo (np. zaraz po połączeniu konta eWeLink). */
  realtime?: (env: Record<string, unknown>) => Promise<void>;
}

type C = Context<AppEnv>;

export function createApp({ limiter, realtime }: AppOptions) {
  const app = new Hono<AppEnv>();

  app.use('*', async (c, next) => {
    c.set('hub', hubFor(c.env));
    await next();
  });

  app.use(
    '*',
    cors({
      origin: (origin, c: C) => (c.get('hub').corsOrigins.includes(origin) ? origin : null),
      allowMethods: ['GET', 'POST', 'DELETE', 'OPTIONS'],
      maxAge: 600,
    }),
  );

  app.onError((err, c) => {
    const e = err as Error & { statusCode?: number };
    const status = e instanceof HttpError ? e.statusCode : e instanceof z.ZodError ? 400 : (e.statusCode ?? 500);
    // Nasze HttpError mają bezpieczne kody (np. ai_not_configured) — przekazujemy je.
    // Nieoczekiwane wyjątki logujemy, a klientowi zwracamy tylko ogólny kod.
    const known = e instanceof HttpError || status < 500;
    if (!known) log.error('unhandled error', { err: e, path: c.req.path });
    return c.json({ error: known ? e.message : 'internal_error' }, status as 400);
  });

  app.notFound((c) => c.json({ error: 'not_found' }, 404));

  function services(c: C) {
    const { db, store, vault, connectors } = c.get('hub');
    if (!db || !store || !vault) throw new HttpError(503, 'hub_not_configured');
    const sync = new SyncService(store, vault, connectors, log, (p) => c.executionCtx.waitUntil(p));
    return { db, store, vault, sync, connectors };
  }

  /** Treść JSON; pusta treść (np. DELETE) to brak treści, nie błąd. */
  async function body(c: C): Promise<unknown> {
    const text = (await c.req.text()).trim();
    if (!text) return undefined;
    try {
      return JSON.parse(text);
    } catch {
      throw new HttpError(400, 'invalid_json');
    }
  }

  /** Weryfikuje token Supabase z nagłówka Authorization i zwraca użytkownika. */
  async function requireAuthUser(c: C) {
    const { db, store } = services(c);
    const header = c.req.header('authorization') ?? '';
    const token = header.startsWith('Bearer ') ? header.slice(7) : '';
    if (!token) throw new HttpError(401, 'unauthorized');
    const { data, error } = await db.auth.getUser(token);
    if (error || !data.user) throw new HttpError(401, 'unauthorized');
    // Konto z 2FA: przy każdym logowaniu najpierw kod z aplikacji.
    if (!mfaSatisfied(data.user, token)) throw new HttpError(401, 'mfa_required');
    // Nowa platforma (Google/Facebook/Microsoft) dołączona do konta z hasłem:
    // najpierw jednorazowe potwierdzenie hasłem konta.
    if (!tokenUsedPassword(token) && (await store.linkPending(data.user.id))) {
      throw new HttpError(401, 'link_required');
    }
    return data.user;
  }

  const requireUser = async (c: C): Promise<string> => (await requireAuthUser(c)).id;

  function providerParam(value: string): Provider {
    if (!['supla', 'ewelink', 'imou', 'hikvision', 'demo'].includes(value)) {
      throw new HttpError(404, 'unknown_provider');
    }
    return value as Provider;
  }

  /** Adres powrotu po OAuth musi wskazywać na naszą aplikację. */
  function safeRedirect(c: C, value: string | undefined): string {
    const origins = c.get('hub').corsOrigins;
    const fallback = origins[0] ?? 'http://localhost:5173';
    if (!value) return fallback;
    if (value.startsWith('sviniarski://')) return value;
    try {
      const u = new URL(value);
      return origins.includes(u.origin) ? value : fallback;
    } catch {
      return fallback;
    }
  }

  const redirectUri = (c: C, provider: Provider) =>
    `${c.get('hub').config.HUB_PUBLIC_URL.replace(/\/+$/, '')}/v1/integrations/${provider}/callback`;

  // ───────────────────────── Diagnostyka ─────────────────────────

  app.get('/health', (c) => {
    const hub = c.get('hub');
    return c.json({
      status: 'ok',
      version: '0.3.0',
      runtime: 'cloudflare-workers',
      ready: hub.ready,
      oauth: {
        supla: Boolean(hub.config.SUPLA_CLIENT_ID && hub.config.SUPLA_CLIENT_SECRET),
        ewelink: Boolean(hub.config.EWELINK_APP_ID && hub.config.EWELINK_APP_SECRET),
        imou: Boolean(hub.config.IMOU_APP_ID && hub.config.IMOU_APP_SECRET),
        demo: true,
      },
      ai: Boolean(hub.config.AI_BASE_URL || (hub.config.CLOUDFLARE_ACCOUNT_ID && hub.config.CLOUDFLARE_AI_TOKEN)),
      analytics: hub.ready,
    });
  });

  app.get('/v1/me', async (c) => {
    const { store } = services(c);
    const userId = await requireUser(c);
    return c.json({ userId, platformAdmin: await store.isPlatformAdmin(userId) });
  });

  // ───────────────────────── Kamery (model instalatora) ─────────────────────────

  async function requirePlatformAdmin(c: C) {
    const { store } = services(c);
    const userId = await requireUser(c);
    if (!(await store.isPlatformAdmin(userId))) throw new HttpError(403, 'forbidden');
    return userId;
  }

  /** Wszystkie kamery na koncie instalatora (Imou) — tylko dla administratora platformy. */
  app.get('/v1/admin/imou/cameras', async (c) => {
    await requirePlatformAdmin(c);
    const { imou } = c.get('hub');
    if (!imou.isConfigured()) throw new HttpError(503, 'provider_not_configured');
    try {
      imou.client.onDiagnostics = (info) => log.info('imou device list', info);
      return c.json({ cameras: await imou.client.listCameras() });
    } catch (e) {
      log.warn('imou list failed', { code: (e as { code?: string }).code, message: e instanceof Error ? e.message : String(e) });
      throw new HttpError(502, 'imou_failed');
    }
  });

  /**
   * Przypisanie kamer do domu (administrator platformy, który jest też
   * administratorem tego domu). Pusta lista = odpięcie wszystkich kamer.
   */
  app.post('/v1/integrations/imou/cameras', async (c) => {
    const { store, vault } = services(c);
    const { imou } = c.get('hub');
    const userId = await requirePlatformAdmin(c);
    const input = z
      .object({
        homeId: z.string().uuid(),
        cameras: z.array(z.object({ deviceId: z.string().min(1).max(64), channelId: z.string().max(8).default('0') })).max(64),
      })
      .parse(await body(c));
    const homeId = await store.adminHome(userId, input.homeId);
    if (!imou.isConfigured()) throw new HttpError(503, 'provider_not_configured');

    const tokens = { accessToken: 'imou', extra: { cameras: input.cameras } };
    let devices;
    try {
      devices = await imou.listDevices(tokens);
    } catch (e) {
      log.warn('imou assign failed', { code: (e as { code?: string }).code, message: e instanceof Error ? e.message : String(e) });
      throw new HttpError(502, 'imou_failed');
    }
    const integrationId = await store.saveIntegration({
      homeId,
      provider: 'imou',
      userId,
      accountLabel: 'Imou',
      ciphertext: vault.encrypt(tokens),
    });
    await store.syncDevices({ id: integrationId }, devices);
    await store.deleteDevicesExcept(integrationId, devices.map((d) => d.externalId));
    await store.logEvent({ homeId, kind: 'integration_connected', payload: { provider: 'imou' }, actor: userId });
    return c.json({ integrationId, cameras: devices.length });
  });

  /** Adresy strumieni na żywo — krótki bufor, żeby nie tworzyć ich przy każdym otwarciu. */
  const liveCache = new Map<string, { hls: string; cover?: string; alts: string[]; at: number }>();

  /**
   * Podgląd na żywo (HLS) — tylko dla domowników. Adres strumienia daje
   * dostęp do obrazu, więc wydajemy go wyłącznie osobom z tego domu.
   */
  app.get('/v1/devices/:id/live', async (c) => {
    const { store } = services(c);
    const { imou } = c.get('hub');
    const userId = await requireUser(c);
    const device = await store.device(c.req.param('id'));
    if (!device || device.type !== 'camera') throw new HttpError(404, 'device_not_found');
    if (!(await store.role(userId, device.home_id))) throw new HttpError(403, 'forbidden');
    if (device.provider !== 'imou') throw new HttpError(501, 'live_unsupported');
    const streamId = c.req.query('quality') === 'hd' ? 0 : 1;
    const key = `${device.id}:${streamId}`;
    const hit = liveCache.get(key);
    if (hit && Date.now() - hit.at < 10 * 60_000) return c.json({ hls: hit.hls, cover: hit.cover, alts: hit.alts });

    const [deviceId, channelId = '0'] = device.external_id.split(':');
    try {
      const integration = await store.integration(device.integration_id);
      const tokens = integration ? await services(c).sync.tokensFor(integration, integration.ciphertext) : null;
      const client = tokens && ImouConnector.isOAuth(tokens) ? imou.userClient(tokens) : imou.client;
      const live = await client.liveStream(deviceId, channelId, streamId as 0 | 1);
      liveCache.set(key, { ...live, at: Date.now() });
      return c.json(live);
    } catch (e) {
      const code = (e as { code?: string }).code;
      log.warn('imou live failed', { code, message: e instanceof Error ? e.message : String(e) });
      throw new HttpError(code === 'DV1007' || code === 'DV1020' ? 409 : 502, code === 'DV1007' || code === 'DV1020' ? 'camera_offline' : `live_failed_${code ?? 'unknown'}`);
    }
  });

  /** Ostatnie zdjęcie z kamery (krótki bufor: Imou pozwala na 1 zdjęcie/s). */
  const recentSnapshots = new Map<string, { url: string; at: number }>();

  /**
   * Zdjęcie z kamery przez Hub: aplikacja nie zna adresów u producenta, a
   * przeglądarka nie blokuje obrazu (CORS). Tylko dla domowników.
   */
  app.get('/v1/devices/:id/snapshot', async (c) => {
    const { store } = services(c);
    const { imou } = c.get('hub');
    const userId = await requireUser(c);
    const device = await store.device(c.req.param('id'));
    if (!device || device.type !== 'camera') throw new HttpError(404, 'device_not_found');
    if (!(await store.role(userId, device.home_id))) throw new HttpError(403, 'forbidden');
    if (device.provider !== 'imou') throw new HttpError(501, 'snapshot_unsupported');
    const [deviceId, channelId = '0'] = device.external_id.split(':');

    let url: string;
    const recent = recentSnapshots.get(device.id);
    try {
      if (recent && Date.now() - recent.at < 1500) {
        url = recent.url;
      } else {
        // Kamera z konta klienta (OAuth) → jego token; przypisana przez instalatora → konto instalatora.
        const integration = await store.integration(device.integration_id);
        const tokens = integration ? await services(c).sync.tokensFor(integration, integration.ciphertext) : null;
        const client = tokens && ImouConnector.isOAuth(tokens) ? imou.userClient(tokens) : imou.client;
        url = await client.snapshotUrl(deviceId, channelId);
        recentSnapshots.set(device.id, { url, at: Date.now() });
      }
    } catch (e) {
      const code = (e as { code?: string }).code;
      log.warn('imou snapshot failed', { code });
      throw new HttpError(code === 'DV1007' || code === 'DV1020' ? 409 : 502, code === 'DV1007' || code === 'DV1020' ? 'camera_offline' : 'snapshot_failed');
    }
    // Imou wgrywa zdjęcie kilka sekund po wywołaniu — próbujemy do ~8 s.
    // Typ rozpoznajemy po zawartości (serwer plików bywa „octet-stream”).
    let last: { status?: number; type?: string; bytes?: number } = {};
    for (let attempt = 0; attempt < 8; attempt++) {
      const img = await fetch(url, { signal: AbortSignal.timeout(8000) }).catch(() => null);
      if (img?.ok) {
        const bytes = new Uint8Array(await img.arrayBuffer());
        const type = imageType(bytes);
        if (type) return new Response(bytes, { headers: { 'content-type': type, 'cache-control': 'no-store' } });
        last = { status: img.status, type: img.headers.get('content-type') ?? '', bytes: bytes.length };
      } else {
        last = { status: img?.status, type: img?.headers.get('content-type') ?? '' };
      }
      await new Promise((r) => setTimeout(r, 1000));
    }
    log.warn('imou snapshot file not ready', last);
    throw new HttpError(504, 'snapshot_not_ready');
  });

  /**
   * Zdjęcie profilowe z Google / Facebooka: kopia w Storage, tylko gdy
   * użytkownik nie ma jeszcze własnego zdjęcia.
   */
  app.post('/v1/me/avatar/import', async (c) => {
    const { db, store } = services(c);
    const user = await requireAuthUser(c);
    if (await store.avatarUrl(user.id)) return c.json({ imported: false, reason: 'has_avatar' });

    for (const url of avatarCandidates(user)) {
      let image;
      try {
        image = await downloadAvatar(url);
      } catch {
        continue;
      }
      if (!image) continue;
      const path = `${user.id}/avatar-${Date.now()}.${image.ext}`;
      const up = await db.storage.from('avatars').upload(path, image.bytes, { contentType: image.type, upsert: false });
      if (up.error) {
        log.warn('avatar upload failed', { message: up.error.message });
        throw new HttpError(502, 'avatar_upload_failed');
      }
      const publicUrl = db.storage.from('avatars').getPublicUrl(path).data.publicUrl;
      // Ktoś zdążył ustawić własne zdjęcie w międzyczasie — sprzątamy kopię.
      if (!(await store.setAvatarIfEmpty(user.id, publicUrl))) {
        await db.storage.from('avatars').remove([path]);
        return c.json({ imported: false, reason: 'has_avatar' });
      }
      return c.json({ imported: true, url: publicUrl });
    }
    return c.json({ imported: false, reason: 'no_photo' });
  });

  /**
   * Usunięcie konta (wymagają tego App Store i Google Play). Sesja musi być
   * pełna (2FA, potwierdzone połączenia), a konto z hasłem potwierdza je hasłem.
   * Domy z innymi domownikami przechodzą na administratora, reszta znika.
   */
  app.post('/v1/me/delete', async (c) => {
    const { db, store } = services(c);
    const { config } = c.get('hub');
    const user = await requireAuthUser(c);
    const input = z.object({ password: z.string().max(200).optional() }).parse((await body(c)) ?? {});

    if (await store.hasPassword(user.id)) {
      if (!input.password || !user.email) throw new HttpError(400, 'password_required');
      const res = await fetch(`${config.SUPABASE_URL!.replace(/\/+$/, '')}/auth/v1/token?grant_type=password`, {
        method: 'POST',
        headers: { apikey: config.SUPABASE_SECRET_KEY!, 'content-type': 'application/json' },
        body: JSON.stringify({ email: user.email, password: input.password }),
      });
      if (!res.ok) throw new HttpError(403, 'wrong_password');
    }

    // Zdjęcia profilowe (folder użytkownika w Storage).
    const files = await db.storage.from('avatars').list(user.id, { limit: 100 });
    const paths = (files.data ?? []).map((f) => `${user.id}/${f.name}`);
    if (paths.length) await db.storage.from('avatars').remove(paths);

    await store.deleteAccountData(user.id);
    const { error } = await db.auth.admin.deleteUser(user.id);
    if (error) {
      log.error('account delete failed', { message: error.message });
      throw new HttpError(502, 'delete_failed');
    }
    log.info('account deleted');
    return c.json({ ok: true });
  });

  // ───────────────────────── Integracje ─────────────────────────

  /** Supla: połączenie tokenem osobistym (bez rejestrowania aplikacji OAuth). */
  app.post('/v1/integrations/supla/token', async (c) => {
    const { store, vault, sync } = services(c);
    const { supla } = c.get('hub');
    const userId = await requireUser(c);
    const input = z
      .object({ token: z.string().min(20).max(2000), homeId: z.string().uuid().optional() })
      .parse(await body(c));
    const homeId = await store.adminHome(userId, input.homeId);

    let tokens;
    try {
      tokens = supla.fromPersonalToken(input.token);
    } catch (e) {
      log.warn('supla token format rejected', { message: e instanceof Error ? e.message : String(e) });
      throw new HttpError(400, 'invalid_token');
    }
    // Sprawdzamy token od razu — lepiej odrzucić go teraz niż zapisać zły.
    let devices;
    try {
      devices = await supla.listDevices(tokens);
    } catch (e) {
      // Bez tokenu w logu: tylko serwer, kod i komunikat Supli.
      log.warn('supla rejected token', {
        server: String(tokens.extra?.apiUrl ?? ''),
        status: (e as { status?: number }).status,
        message: e instanceof Error ? e.message : String(e),
      });
      throw new HttpError(400, 'supla_rejected_token');
    }

    const integrationId = await store.saveIntegration({
      homeId,
      provider: 'supla',
      userId,
      accountLabel: await supla.accountLabel(tokens),
      ciphertext: vault.encrypt(tokens),
    });
    await store.syncDevices({ id: integrationId }, devices);
    await store.logEvent({ homeId, kind: 'integration_connected', payload: { provider: 'supla' }, actor: userId });
    sync.syncSoon(integrationId, 0);
    return c.json({ integrationId, devices: devices.length });
  });

  /** Dom demonstracyjny: przykładowe urządzenia do wypróbowania aplikacji. */
  app.post('/v1/integrations/demo/connect', async (c) => {
    const { store, vault } = services(c);
    const userId = await requireUser(c);
    const input = z.object({ homeId: z.string().uuid().optional() }).optional().parse(await body(c));
    const homeId = await store.adminHome(userId, input?.homeId);
    const integrationId = await store.saveIntegration({
      homeId,
      provider: 'demo',
      userId,
      accountLabel: 'Sviniarski Demo',
      ciphertext: vault.encrypt({ accessToken: 'demo' }),
    });
    await store.syncDevices({ id: integrationId }, demoDevices);
    // Tydzień przykładowej historii, żeby wykresy było widać od razu.
    const targets = await store.sampleTargets(['energy_meter', 'thermometer']);
    const backfill = targets
      .filter((d) => d.home_id === homeId && d.provider === 'demo')
      .flatMap((d) => demoBackfill(d.type, d.state).map((r) => ({ device_id: d.id, home_id: homeId, ts: r.ts, values: r.values })));
    await store.insertSamples(backfill);
    await store.logEvent({ homeId, kind: 'integration_connected', payload: { provider: 'demo' }, actor: userId });
    return c.json({ integrationId, devices: demoDevices.length });
  });

  // ───────── Imou: logowanie klienta jego kontem Imou ─────────

  /**
   * Zapisuje połączenie konta Imou klienta i od razu sprawdza, co działa
   * z tokenem klienta (lista kamer, zdjęcie) — wynik trafia do logu.
   */
  async function finishImouOAuth(c: C, userId: string, homeId: string, tokens: OAuthTokens) {
    const { store, vault } = services(c);
    const { imou } = c.get('hub');
    const integrationId = await store.saveIntegration({ homeId, provider: 'imou', userId, accountLabel: 'Imou', ciphertext: vault.encrypt(tokens) });
    await store.logEvent({ homeId, kind: 'integration_connected', payload: { provider: 'imou' }, actor: userId });
    let devices: UnifiedDevice[] = [];
    let listError: string | undefined;
    try {
      devices = await imou.listDevices(tokens);
      await store.syncDevices({ id: integrationId }, devices);
    } catch (e) {
      listError = (e as { code?: string }).code ?? (e instanceof Error ? e.message : 'error');
      await store.setStatus(integrationId, 'error', `imou:${listError}`);
    }
    let snapshot = 'skipped';
    const first = devices[0];
    if (first) {
      const [deviceId, channelId = '0'] = first.externalId.split(':');
      try {
        await imou.userClient(tokens).snapshotUrl(deviceId, channelId);
        snapshot = 'ok';
      } catch (e) {
        snapshot = (e as { code?: string }).code ?? 'error';
      }
    }
    log.info('imou oauth connected', { devices: devices.length, listError, snapshot });
    return { integrationId, devices: devices.length, listError, snapshot };
  }

  /** Imou krok 1: adres strony logowania Imou (z konsoli projektu OAuth). */
  app.get('/v1/integrations/imou/authorize', async (c) => {
    const { store } = services(c);
    const { imou, config } = c.get('hub');
    if (!imou.isOAuthConfigured()) throw new HttpError(503, 'provider_not_configured');
    const userId = await requireUser(c);
    const homeId = await store.adminHome(userId, c.req.query('homeId'));
    const state = signState(config.ENCRYPTION_KEY!, { userId, homeId, provider: 'imou', redirect: safeRedirect(c, c.req.query('redirect')) });
    return c.json({ url: imou.authorizeUrl(state) });
  });

  /**
   * Imou krok 2: powrót z logowania. Dokumentacja Imou nie mówi, czy wraca
   * `state` ani czy to GET czy POST — obsługujemy oba. Bez `state` przekazujemy
   * kod do aplikacji, która kończy połączenie jako zalogowany użytkownik.
   */
  app.on(['GET', 'POST'], '/v1/integrations/imou/callback', async (c) => {
    const { config } = c.get('hub');
    let code = c.req.query('code');
    let stateRaw = c.req.query('state');
    if (!code && c.req.method === 'POST') {
      const type = c.req.header('content-type') ?? '';
      const data = type.includes('json')
        ? ((await c.req.json().catch(() => ({}))) as Record<string, unknown>)
        : Object.fromEntries((await c.req.formData().catch(() => new FormData())).entries());
      code = typeof data.code === 'string' ? data.code : undefined;
      stateRaw = typeof data.state === 'string' ? data.state : stateRaw;
    }
    log.info('imou callback', { method: c.req.method, hasCode: Boolean(code), hasState: Boolean(stateRaw) });
    const appOrigin = c.get('hub').corsOrigins[0] ?? 'https://systems.sviniarskico.com';
    if (!code) return c.redirect(`${appOrigin}/?imou=cancelled#/advanced/integrations`);

    if (stateRaw) {
      try {
        const state = verifyState(config.ENCRYPTION_KEY!, stateRaw);
        const tokens = await c.get('hub').imou.exchangeCode(code);
        const r = await finishImouOAuth(c, state.userId, state.homeId, tokens);
        const back = new URL(state.redirect);
        back.searchParams.set('integration', 'imou');
        back.searchParams.set('status', r.listError ? 'error' : 'ok');
        return c.redirect(back.toString());
      } catch (e) {
        log.warn('imou callback with state failed', { code: (e as { code?: string }).code });
      }
    }
    // Bez `state`: aplikacja dokończy (POST /v1/integrations/imou/oauth).
    if (c.req.method === 'POST') return c.json({ ok: true });
    return c.redirect(`${appOrigin}/?imou_code=${encodeURIComponent(code)}#/advanced/integrations`);
  });

  /** Imou krok 3 (gdy Imou nie oddaje `state`): aplikacja przekazuje kod jako zalogowany użytkownik. */
  app.post('/v1/integrations/imou/oauth', async (c) => {
    const { store } = services(c);
    const { imou } = c.get('hub');
    if (!imou.isOAuthConfigured()) throw new HttpError(503, 'provider_not_configured');
    const userId = await requireUser(c);
    const input = z.object({ homeId: z.string().uuid().optional(), code: z.string().min(4).max(512) }).parse(await body(c));
    const homeId = await store.adminHome(userId, input.homeId);
    let tokens: OAuthTokens;
    try {
      tokens = await imou.exchangeCode(input.code);
    } catch (e) {
      log.warn('imou code exchange failed', { code: (e as { code?: string }).code });
      throw new HttpError(400, 'imou_code_invalid');
    }
    return c.json(await finishImouOAuth(c, userId, homeId, tokens));
  });

  /** OAuth krok 1: adres strony zgody dostawcy. */
  app.get('/v1/integrations/:provider/authorize', async (c) => {
    const { store } = services(c);
    const { connectors, config } = c.get('hub');
    const provider = providerParam(c.req.param('provider'));
    const connector = connectors[provider];
    if (!connector.isConfigured()) throw new HttpError(503, 'provider_not_configured');
    const userId = await requireUser(c);
    const homeId = await store.adminHome(userId, c.req.query('homeId'));
    const state = signState(config.ENCRYPTION_KEY!, {
      userId,
      homeId,
      provider,
      redirect: safeRedirect(c, c.req.query('redirect')),
    });
    return c.json({ url: connector.authorizeUrl(state, redirectUri(c, provider)) });
  });

  /** OAuth krok 2: dostawca wraca tutaj z kodem; wracamy do aplikacji. */
  app.get('/v1/integrations/:provider/callback', async (c) => {
    const { store, vault, sync } = services(c);
    const { connectors, config, supla } = c.get('hub');
    const provider = providerParam(c.req.param('provider'));
    let state;
    try {
      state = verifyState(config.ENCRYPTION_KEY!, c.req.query('state') ?? '');
    } catch {
      throw new HttpError(400, 'invalid_state');
    }
    const back = new URL(state.redirect);
    back.searchParams.set('integration', provider);
    const code = c.req.query('code');
    if (state.provider !== provider || !code || c.req.query('error')) {
      back.searchParams.set('status', 'cancelled');
      return c.redirect(back.toString());
    }
    try {
      const tokens = await connectors[provider].exchangeCode(code, redirectUri(c, provider), { region: c.req.query('region') });
      const integrationId = await store.saveIntegration({
        homeId: state.homeId,
        provider,
        userId: state.userId,
        accountLabel: provider === 'supla' ? await supla.accountLabel(tokens) : undefined,
        ciphertext: vault.encrypt(tokens),
      });
      await store.logEvent({ homeId: state.homeId, kind: 'integration_connected', payload: { provider }, actor: state.userId });
      sync.syncSoon(integrationId, 0);
      if (provider === 'ewelink' && realtime) {
        c.executionCtx.waitUntil(realtime(c.env).catch((e) => log.warn('realtime ensure failed', { err: e })));
      }
      back.searchParams.set('status', 'ok');
    } catch (e) {
      log.warn('oauth callback failed', { err: e, provider });
      back.searchParams.set('status', 'error');
    }
    return c.redirect(back.toString());
  });

  app.delete('/v1/integrations/:provider', async (c) => {
    const { store } = services(c);
    const provider = providerParam(c.req.param('provider'));
    const userId = await requireUser(c);
    const homeId = await store.adminHome(userId, c.req.query('homeId'));
    await store.removeIntegration(homeId, provider);
    await store.logEvent({ homeId, kind: 'integration_disconnected', payload: { provider }, actor: userId });
    return c.json({ ok: true });
  });

  // ───────────────────────── Sterowanie ─────────────────────────

  app.post('/v1/devices/:id/command', async (c) => {
    const { store, sync, connectors } = services(c);
    const userId = await requireUser(c);
    // Czas przyjęcia polecenia: od niego liczy się ruch bramy w innych aplikacjach.
    const receivedAt = new Date();
    const raw = await body(c);
    const command = commandSchema.parse(raw);
    const meta = commandMeta(raw, receivedAt);
    const device = await store.device(c.req.param('id'));
    if (!device) throw new HttpError(404, 'device_not_found');
    if (!canControl(await store.role(userId, device.home_id))) throw new HttpError(403, 'forbidden');

    await runCommand({ store, sync, connectors }, device, command);
    await store.logEvent({
      homeId: device.home_id,
      deviceId: device.id,
      kind: 'command',
      // Nazwa zapamiętana w chwili akcji — historia ma sens nawet po zmianie nazwy.
      payload: { ...command, ...meta, device: device.name, type: device.type },
      actor: userId,
    });
    return c.json({ ok: true });
  });

  /** Uruchamia scenę: wszystkie polecenia naraz, niezależnie od marki urządzeń. */
  app.post('/v1/scenes/:id/run', async (c) => {
    const { store, sync, connectors } = services(c);
    const userId = await requireUser(c);
    const { client } = commandMeta(await body(c));
    const scene = await store.scene(c.req.param('id'));
    if (!scene) throw new HttpError(404, 'scene_not_found');
    if (!canControl(await store.role(userId, scene.home_id))) throw new HttpError(403, 'forbidden');

    const results = await Promise.allSettled(
      (scene.actions ?? []).map(async (action) => {
        const command = commandSchema.parse(action.command);
        const device = await store.device(action.device_id);
        // Urządzenie musi należeć do tego samego domu co scena.
        if (!device || device.home_id !== scene.home_id) throw new HttpError(404, 'device_not_found');
        await runCommand({ store, sync, connectors }, device, command);
      }),
    );
    const failed = results.filter((r) => r.status === 'rejected').length;
    await store.logEvent({
      homeId: scene.home_id,
      kind: 'scene_run',
      payload: { scene: scene.id, name: scene.name, failed, ...(client ? { client } : {}) },
      actor: userId,
    });
    return c.json({ ok: failed === 0, total: results.length, failed });
  });

  // ───────────────────────── Analityka (funkcje SQL) ─────────────────────────

  /**
   * Dane do wykresów liczy baza (hub_device_charts / hub_device_forecast).
   * Hub sprawdza, czy użytkownik należy do domu urządzenia — funkcje
   * są dostępne tylko z kluczem secret.
   */
  async function deviceForUser(c: C) {
    const { store } = services(c);
    const userId = await requireUser(c);
    const device = await store.device(c.req.param('id')!);
    if (!device) throw new HttpError(404, 'device_not_found');
    if (!(await store.role(userId, device.home_id))) throw new HttpError(403, 'forbidden');
    return { store, device };
  }

  app.get('/v1/devices/:id/charts', async (c) => {
    const range = z.enum(['24h', '7d', '30d']).default('24h').parse(c.req.query('range'));
    // Wyszukiwanie po dacie: zakres kończy się w chwili `end` (nie później niż teraz).
    const endParam = c.req.query('end');
    const endMs = endParam ? Date.parse(endParam) : NaN;
    if (endParam && Number.isNaN(endMs)) throw new HttpError(400, 'invalid_end');
    const end = Number.isNaN(endMs) || endMs >= Date.now() ? undefined : new Date(endMs).toISOString();
    const { store, device } = await deviceForUser(c);
    try {
      return c.json(await store.charts(device.id, range, end));
    } catch (e) {
      log.error('charts failed', { err: e });
      throw new HttpError(502, 'analytics_failed');
    }
  });

  app.get('/v1/devices/:id/forecast', async (c) => {
    const { store, device } = await deviceForUser(c);
    try {
      return c.json(await store.forecast(device.id));
    } catch (e) {
      log.error('forecast failed', { err: e });
      throw new HttpError(502, 'analytics_failed');
    }
  });

  // ───────────────────────── Asystent AI ─────────────────────────

  const assistantSchema = z.object({
    homeId: z.string().uuid(),
    locale: z.enum(['pl', 'en', 'de', 'uk']).default('pl'),
    messages: z
      .array(z.object({ role: z.enum(['user', 'assistant']), content: z.string().min(1).max(2000) }))
      .min(1)
      .max(20),
  });

  /**
   * Rozmowa z asystentem. Do modelu trafia tylko treść rozmowy i stan
   * bieżącego domu pod aliasami — bez e-maili, identyfikatorów i tokenów.
   * Treści rozmów nie są logowane ani zapisywane.
   */
  app.post('/v1/assistant', async (c) => {
    const { store, sync, connectors } = services(c);
    const { chat, config } = c.get('hub');
    if (!chat) throw new HttpError(503, 'ai_not_configured');
    const userId = await requireUser(c);
    const input = assistantSchema.parse(await body(c));
    const role = await store.role(userId, input.homeId);
    if (!role) throw new HttpError(403, 'forbidden');
    if (!(await limiter(c.env).allow(`ai:${userId}`, config.AI_RATE_LIMIT, 10 * 60_000))) {
      throw new HttpError(429, 'rate_limited');
    }

    const snapshot = await store.homeSnapshot(input.homeId);
    try {
      const result = await runAssistant(
        {
          chat,
          snapshot,
          canControl: canControl(role),
          executeDevice: async (deviceId, command) => {
            const device = await store.device(deviceId);
            if (!device || device.home_id !== input.homeId) throw new Error('device_not_found');
            await runCommand({ store, sync, connectors }, device, command);
            await store.logEvent({
              homeId: input.homeId,
              deviceId,
              kind: 'command',
              payload: { ...command, device: device.name, type: device.type, via: 'assistant' },
              actor: userId,
            });
          },
          runScene: async (sceneId) => {
            const scene = await store.scene(sceneId);
            if (!scene || scene.home_id !== input.homeId) throw new Error('scene_not_found');
            await Promise.allSettled(
              (scene.actions ?? []).map(async (a) => {
                const device = await store.device(a.device_id);
                if (device && device.home_id === input.homeId) {
                  await runCommand({ store, sync, connectors }, device, commandSchema.parse(a.command));
                }
              }),
            );
            await store.logEvent({ homeId: input.homeId, kind: 'scene_run', payload: { scene: scene.id, name: scene.name, via: 'assistant' }, actor: userId });
          },
        },
        { locale: input.locale, messages: input.messages },
      );
      // Tylko liczby — treść rozmowy nie trafia do logów.
      log.info('assistant reply', {
        proposed: result.proposed, executed: result.executed, failed: result.failed, denied: result.denied, client: result.clientActions.length,
      });
      return c.json(result);
    } catch (e) {
      if (e instanceof LlmError) {
        log.warn('llm request failed', { status: e.status });
        throw new HttpError(e.status === 429 ? 429 : 502, e.status === 429 ? 'ai_quota_exceeded' : 'ai_unavailable');
      }
      throw e;
    }
  });

  return app;
}
