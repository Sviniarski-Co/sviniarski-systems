import Fastify, { type FastifyRequest } from 'fastify';
import cors from '@fastify/cors';
import { createClient } from '@supabase/supabase-js';
import { z } from 'zod';

import { config, corsOrigins } from './config.ts';
import { SuplaConnector } from './connectors/supla.ts';
import { EwelinkConnector } from './connectors/ewelink.ts';
import { DemoConnector, demoDevices } from './connectors/demo.ts';
import { canControl, commandSchema, runCommand } from './commands.ts';
import { createChat, LlmError } from './assistant/llm.ts';
import { runAssistant } from './assistant/assistant.ts';
import { RateLimiter } from './assistant/rate-limit.ts';
import { initTracing, traceAgent, tracedChat } from './observability/mlflow.ts';
import type { Connector, Provider } from './connectors/types.ts';
import { createVault } from './crypto.ts';
import { signState, verifyState } from './oauth-state.ts';
import { HttpError, Store } from './store.ts';
import { SyncService } from './sync.ts';
import { Sampler, demoBackfill } from './sampler.ts';
import { mfaSatisfied } from './mfa.ts';

const app = Fastify({ logger: { level: 'info' } });
await app.register(cors, {
  origin: corsOrigins,
  methods: ['GET', 'POST', 'DELETE', 'OPTIONS'],
});

// Pusta treść z nagłówkiem JSON (np. DELETE) nie jest błędem — traktujemy jak brak treści.
app.removeContentTypeParser('application/json');
app.addContentTypeParser('application/json', { parseAs: 'string' }, (_req, body, done) => {
  const text = String(body ?? '').trim();
  if (!text) return done(null, undefined);
  try {
    done(null, JSON.parse(text));
  } catch {
    done(Object.assign(new Error('invalid_json'), { statusCode: 400 }), undefined);
  }
});

const supla = new SuplaConnector(config);
const connectors: Record<Provider, Connector> = {
  supla,
  ewelink: new EwelinkConnector(config),
  demo: new DemoConnector(),
};

// Pełne działanie wymaga Supabase i klucza szyfrowania. Bez nich Hub
// startuje w trybie diagnostycznym (tylko /health).
const ready = Boolean(config.SUPABASE_URL && config.SUPABASE_SECRET_KEY && config.ENCRYPTION_KEY);
const db = ready
  ? createClient(config.SUPABASE_URL!, config.SUPABASE_SECRET_KEY!, {
      auth: { persistSession: false, autoRefreshToken: false },
    })
  : null;
const store = db ? new Store(db) : null;
const vault = config.ENCRYPTION_KEY ? createVault(config.ENCRYPTION_KEY) : null;
const sampler = store ? new Sampler(store, app.log, config.SAMPLE_INTERVAL_MINUTES * 60_000) : null;
const sync =
  store && vault
    ? new SyncService(store, vault, connectors, app.log, config.SYNC_INTERVAL_SECONDS * 1000)
    : null;

function services() {
  if (!db || !store || !vault || !sync) throw new HttpError(503, 'hub_not_configured');
  return { db, store, vault, sync };
}

app.setErrorHandler((err: Error & { statusCode?: number }, _req, reply) => {
  const status = err.statusCode ?? (err instanceof z.ZodError ? 400 : 500);
  // Nasze HttpError mają bezpieczne kody (np. ai_not_configured) — przekazujemy je.
  // Nieoczekiwane wyjątki logujemy, a klientowi zwracamy tylko ogólny kod.
  const known = err instanceof HttpError || status < 500;
  if (!known) app.log.error(err);
  reply.code(status).send({ error: known ? err.message : 'internal_error' });
});

/** Weryfikuje token Supabase z nagłówka Authorization i zwraca id użytkownika. */
async function requireUser(req: FastifyRequest): Promise<string> {
  const { db } = services();
  const header = req.headers.authorization ?? '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : '';
  if (!token) throw new HttpError(401, 'unauthorized');
  const { data, error } = await db.auth.getUser(token);
  if (error || !data.user) throw new HttpError(401, 'unauthorized');
  // Konto z 2FA zalogowane samym hasłem: najpierw kod z aplikacji.
  if (!mfaSatisfied(data.user, token)) throw new HttpError(401, 'mfa_required');
  return data.user.id;
}

function providerParam(value: string): Provider {
  if (value !== 'supla' && value !== 'ewelink' && value !== 'demo') {
    throw new HttpError(404, 'unknown_provider');
  }
  return value;
}

/** Adres powrotu po OAuth musi wskazywać na naszą aplikację. */
function safeRedirect(value: string | undefined): string {
  const fallback = corsOrigins[0] ?? 'http://localhost:5173';
  if (!value) return fallback;
  if (value.startsWith('sviniarski://')) return value;
  try {
    const u = new URL(value);
    return corsOrigins.includes(u.origin) ? value : fallback;
  } catch {
    return fallback;
  }
}

const redirectUri = (provider: Provider) =>
  `${config.HUB_PUBLIC_URL.replace(/\/+$/, '')}/v1/integrations/${provider}/callback`;

// ───────────────────────── Diagnostyka ─────────────────────────

app.get('/health', async () => ({
  status: 'ok',
  version: '0.2.0',
  ready,
  oauth: Object.fromEntries(
    Object.values(connectors).map((c) => [c.provider, c.isConfigured()]),
  ),
  ai: Boolean(chat),
  analytics: Boolean(config.ANALYTICS_URL && config.ANALYTICS_TOKEN),
}));

app.get('/v1/me', async (req) => ({ userId: await requireUser(req) }));

// ───────────────────────── Integracje ─────────────────────────

/** Supla: połączenie tokenem osobistym (bez rejestrowania aplikacji OAuth). */
app.post('/v1/integrations/supla/token', async (req) => {
  const { store, vault, sync } = services();
  const userId = await requireUser(req);
  const body = z
    .object({ token: z.string().min(20).max(2000), homeId: z.string().uuid().optional() })
    .parse(req.body);
  const homeId = await store.adminHome(userId, body.homeId);

  let tokens;
  try {
    tokens = supla.fromPersonalToken(body.token);
  } catch {
    throw new HttpError(400, 'invalid_token');
  }
  // Sprawdzamy token od razu — lepiej odrzucić go teraz niż zapisać zły.
  let devices;
  try {
    devices = await supla.listDevices(tokens);
  } catch {
    throw new HttpError(400, 'supla_rejected_token');
  }

  const integrationId = await store.saveIntegration({
    homeId,
    provider: 'supla',
    userId,
    accountLabel: await supla.accountLabel(tokens),
    ciphertext: vault.encrypt(tokens),
  });
  await store.syncDevices({ id: integrationId, home_id: homeId, provider: 'supla', status: 'connected' }, devices);
  await store.setStatus(integrationId, 'connected');
  await store.logEvent({ homeId, kind: 'integration_connected', payload: { provider: 'supla' }, actor: userId });
  sync.syncSoon(integrationId, 0);
  return { integrationId, devices: devices.length };
});

/** Dom demonstracyjny: przykładowe urządzenia do wypróbowania aplikacji. */
app.post<{ Body: { homeId?: string } }>('/v1/integrations/demo/connect', async (req) => {
  const { store, vault } = services();
  const userId = await requireUser(req);
  const homeId = await store.adminHome(userId, req.body?.homeId);
  const integrationId = await store.saveIntegration({
    homeId,
    provider: 'demo',
    userId,
    accountLabel: 'Sviniarski Demo',
    ciphertext: vault.encrypt({ accessToken: 'demo' }),
  });
  await store.syncDevices({ id: integrationId, home_id: homeId, provider: 'demo', status: 'connected' }, demoDevices);
  await store.setStatus(integrationId, 'connected');
  // Tydzień przykładowej historii, żeby wykresy było widać od razu.
  const targets = await store.sampleTargets(['energy_meter', 'thermometer']);
  const backfill = targets
    .filter((d) => d.home_id === homeId && d.provider === 'demo')
    .flatMap((d) => demoBackfill(d.type, d.state).map((r) => ({ device_id: d.id, home_id: homeId, ts: r.ts, values: r.values })));
  await store.insertSamples(backfill);
  await store.logEvent({ homeId, kind: 'integration_connected', payload: { provider: 'demo' }, actor: userId });
  return { integrationId, devices: demoDevices.length };
});

/** OAuth krok 1: adres strony zgody dostawcy. */
app.get<{ Params: { provider: string }; Querystring: { redirect?: string; homeId?: string } }>(
  '/v1/integrations/:provider/authorize',
  async (req) => {
    const { store } = services();
    const provider = providerParam(req.params.provider);
    const connector = connectors[provider];
    if (!connector.isConfigured()) throw new HttpError(503, 'provider_not_configured');
    const userId = await requireUser(req);
    const homeId = await store.adminHome(userId, req.query.homeId);
    const state = signState(config.ENCRYPTION_KEY!, {
      userId,
      homeId,
      provider,
      redirect: safeRedirect(req.query.redirect),
    });
    return { url: connector.authorizeUrl(state, redirectUri(provider)) };
  },
);

/** OAuth krok 2: dostawca wraca tutaj z kodem; wracamy do aplikacji. */
app.get<{ Params: { provider: string }; Querystring: { code?: string; state?: string; error?: string } }>(
  '/v1/integrations/:provider/callback',
  async (req, reply) => {
    const { store, vault, sync } = services();
    const provider = providerParam(req.params.provider);
    let state;
    try {
      state = verifyState(config.ENCRYPTION_KEY!, req.query.state ?? '');
    } catch {
      throw new HttpError(400, 'invalid_state');
    }
    const back = new URL(state.redirect);
    back.searchParams.set('integration', provider);
    if (state.provider !== provider || !req.query.code || req.query.error) {
      back.searchParams.set('status', 'cancelled');
      return reply.redirect(back.toString());
    }
    try {
      const connector = connectors[provider];
      const tokens = await connector.exchangeCode(req.query.code, redirectUri(provider));
      const integrationId = await store.saveIntegration({
        homeId: state.homeId,
        provider,
        userId: state.userId,
        accountLabel: provider === 'supla' ? await supla.accountLabel(tokens) : undefined,
        ciphertext: vault.encrypt(tokens),
      });
      await store.logEvent({ homeId: state.homeId, kind: 'integration_connected', payload: { provider }, actor: state.userId });
      sync.syncSoon(integrationId, 0);
      back.searchParams.set('status', 'ok');
    } catch (e) {
      app.log.warn({ err: e }, 'oauth callback failed');
      back.searchParams.set('status', 'error');
    }
    return reply.redirect(back.toString());
  },
);

app.delete<{ Params: { provider: string }; Querystring: { homeId?: string } }>(
  '/v1/integrations/:provider',
  async (req) => {
    const { store } = services();
    const provider = providerParam(req.params.provider);
    const userId = await requireUser(req);
    const homeId = await store.adminHome(userId, req.query.homeId);
    await store.removeIntegration(homeId, provider);
    await store.logEvent({ homeId, kind: 'integration_disconnected', payload: { provider }, actor: userId });
    return { ok: true };
  },
);

// ───────────────────────── Sterowanie ─────────────────────────

app.post<{ Params: { id: string } }>('/v1/devices/:id/command', async (req) => {
  const { store, sync } = services();
  const userId = await requireUser(req);
  const command = commandSchema.parse(req.body);
  const device = await store.device(req.params.id);
  if (!device) throw new HttpError(404, 'device_not_found');
  if (!canControl(await store.role(userId, device.home_id))) throw new HttpError(403, 'forbidden');

  await runCommand({ store, sync, connectors }, device, command);
  await store.logEvent({
    homeId: device.home_id,
    deviceId: device.id,
    kind: 'command',
    // Nazwa zapamiętana w chwili akcji — historia ma sens nawet po zmianie nazwy.
    payload: { ...command, device: device.name, type: device.type },
    actor: userId,
  });
  return { ok: true };
});

/** Uruchamia scenę: wszystkie polecenia naraz, niezależnie od marki urządzeń. */
app.post<{ Params: { id: string } }>('/v1/scenes/:id/run', async (req) => {
  const { store, sync } = services();
  const userId = await requireUser(req);
  const scene = await store.scene(req.params.id);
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
    payload: { scene: scene.id, name: scene.name, failed },
    actor: userId,
  });
  return { ok: failed === 0, total: results.length, failed };
});

// ───────────────────────── Analityka (FastAPI) ─────────────────────────

/**
 * Dane do wykresów liczy serwis analityki (FastAPI, wewnętrzny). Hub sprawdza,
 * czy użytkownik należy do domu urządzenia, i dopiero wtedy przekazuje żądanie
 * z tajnym tokenem — serwis analityki nie jest dostępny z zewnątrz.
 */
async function analytics(req: FastifyRequest, deviceId: string, path: string, query = '') {
  const { store } = services();
  if (!config.ANALYTICS_URL || !config.ANALYTICS_TOKEN) throw new HttpError(503, 'analytics_not_configured');
  const userId = await requireUser(req);
  const device = await store.device(deviceId);
  if (!device) throw new HttpError(404, 'device_not_found');
  if (!(await store.role(userId, device.home_id))) throw new HttpError(403, 'forbidden');

  let res: Response;
  try {
    res = await fetch(`${config.ANALYTICS_URL.replace(/\/+$/, '')}/v1/devices/${encodeURIComponent(deviceId)}/${path}${query}`, {
      headers: { 'x-internal-token': config.ANALYTICS_TOKEN },
      signal: AbortSignal.timeout(20_000),
    });
  } catch {
    throw new HttpError(503, 'analytics_unavailable');
  }
  if (!res.ok) throw new HttpError(res.status === 404 ? 404 : 502, res.status === 404 ? 'device_not_found' : 'analytics_failed');
  return res.json();
}

app.get<{ Params: { id: string }; Querystring: { range?: string } }>('/v1/devices/:id/charts', async (req) => {
  const range = z.enum(['24h', '7d', '30d']).default('24h').parse(req.query.range);
  return analytics(req, req.params.id, 'charts', `?range=${range}`);
});

app.get<{ Params: { id: string } }>('/v1/devices/:id/forecast', async (req) =>
  analytics(req, req.params.id, 'forecast'),
);

// ───────────────────────── Asystent AI ─────────────────────────

const rawChat = createChat(config);
const chat = rawChat ? tracedChat(rawChat, config.AI_MODEL) : null;
const aiLimiter = new RateLimiter(config.AI_RATE_LIMIT, 10 * 60_000);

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
app.post('/v1/assistant', async (req) => {
  const { store, sync } = services();
  if (!chat) throw new HttpError(503, 'ai_not_configured');
  const userId = await requireUser(req);
  const body = assistantSchema.parse(req.body);
  const role = await store.role(userId, body.homeId);
  if (!role) throw new HttpError(403, 'forbidden');
  if (!aiLimiter.allow(userId)) throw new HttpError(429, 'rate_limited');

  const snapshot = await store.homeSnapshot(body.homeId);
  try {
    const result = await traceAgent(
      'assistant.reply',
      // Bez treści rozmowy (chyba że MLFLOW_TRACE_CONTENT=true): tylko rozmiary.
      config.MLFLOW_TRACE_CONTENT
        ? { locale: body.locale, messages: body.messages }
        : { locale: body.locale, messages: body.messages.length, devices: snapshot.devices.length, scenes: snapshot.scenes.length },
      () => runAssistant(
      {
        chat,
        snapshot,
        canControl: canControl(role),
        executeDevice: async (deviceId, command) => {
          const device = await store.device(deviceId);
          if (!device || device.home_id !== body.homeId) throw new Error('device_not_found');
          await runCommand({ store, sync, connectors }, device, command);
          await store.logEvent({
            homeId: body.homeId,
            deviceId,
            kind: 'command',
            payload: { ...command, device: device.name, type: device.type, via: 'assistant' },
            actor: userId,
          });
        },
        runScene: async (sceneId) => {
          const scene = await store.scene(sceneId);
          if (!scene || scene.home_id !== body.homeId) throw new Error('scene_not_found');
          await Promise.allSettled(
            (scene.actions ?? []).map(async (a) => {
              const device = await store.device(a.device_id);
              if (device && device.home_id === body.homeId) {
                await runCommand({ store, sync, connectors }, device, commandSchema.parse(a.command));
              }
            }),
          );
          await store.logEvent({ homeId: body.homeId, kind: 'scene_run', payload: { scene: scene.id, name: scene.name, via: 'assistant' }, actor: userId });
        },
      },
      { locale: body.locale, messages: body.messages },
    ),
      (r) => ({
        proposed: r.proposed, executed: r.executed, failed: r.failed, denied: r.denied, client: r.clientActions.length,
        ...(config.MLFLOW_TRACE_CONTENT ? { reply: r.reply } : {}),
      }),
      { model: config.AI_MODEL },
    );
    // Tylko liczby — treść rozmowy nie trafia do logów.
    app.log.info(
      { proposed: result.proposed, executed: result.executed, failed: result.failed, denied: result.denied, client: result.clientActions.length },
      'assistant reply',
    );
    return result;
  } catch (e) {
    if (e instanceof LlmError) {
      app.log.warn({ status: e.status }, 'llm request failed');
      throw new HttpError(e.status === 429 ? 429 : 502, e.status === 429 ? 'ai_quota_exceeded' : 'ai_unavailable');
    }
    throw e;
  }
});

// ───────────────────────── Start ─────────────────────────

// MLflow (opcjonalnie): błąd połączenia nie może zatrzymać Huba.
await initTracing({
  trackingUri: config.MLFLOW_TRACKING_URI,
  experiment: config.MLFLOW_EXPERIMENT,
  traceContent: config.MLFLOW_TRACE_CONTENT,
}).then(
  (on) => on && app.log.info({ experiment: config.MLFLOW_EXPERIMENT }, 'MLflow tracing enabled'),
  (e) => app.log.warn({ err: e }, 'MLflow tracing disabled (server unreachable)'),
);

if (sync) sync.start();
if (sampler) sampler.start();
else app.log.warn('Hub w trybie diagnostycznym: brak SUPABASE_URL / SUPABASE_SECRET_KEY / ENCRYPTION_KEY');

await app.listen({ port: config.PORT, host: config.HOST });
