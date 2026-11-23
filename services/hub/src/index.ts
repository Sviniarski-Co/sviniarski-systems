import Fastify, { type FastifyRequest } from 'fastify';
import cors from '@fastify/cors';
import { createClient } from '@supabase/supabase-js';
import { z } from 'zod';

import { config, corsOrigins } from './config.ts';
import { SuplaConnector } from './connectors/supla.ts';
import { EwelinkConnector } from './connectors/ewelink.ts';
import type { Connector, Provider } from './connectors/types.ts';
import { createVault } from './crypto.ts';
import { signState, verifyState } from './oauth-state.ts';
import { HttpError, Store } from './store.ts';
import { SyncService } from './sync.ts';

const app = Fastify({ logger: { level: 'info' } });
await app.register(cors, {
  origin: corsOrigins,
  methods: ['GET', 'POST', 'DELETE', 'OPTIONS'],
});

const supla = new SuplaConnector(config);
const connectors: Record<Provider, Connector> = {
  supla,
  ewelink: new EwelinkConnector(config),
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
  if (status >= 500) app.log.error(err);
  reply.code(status).send({ error: status >= 500 ? 'internal_error' : err.message });
});

/** Weryfikuje token Supabase z nagłówka Authorization i zwraca id użytkownika. */
async function requireUser(req: FastifyRequest): Promise<string> {
  const { db } = services();
  const header = req.headers.authorization ?? '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : '';
  if (!token) throw new HttpError(401, 'unauthorized');
  const { data, error } = await db.auth.getUser(token);
  if (error || !data.user) throw new HttpError(401, 'unauthorized');
  return data.user.id;
}

function providerParam(value: string): Provider {
  if (value !== 'supla' && value !== 'ewelink') throw new HttpError(404, 'unknown_provider');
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
  ai: Boolean(config.ANTHROPIC_API_KEY),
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

const commandSchema = z.discriminatedUnion('kind', [
  z.object({ kind: z.literal('turn_on') }),
  z.object({ kind: z.literal('turn_off') }),
  z.object({ kind: z.literal('toggle') }),
  z.object({ kind: z.literal('set_brightness'), value: z.number().min(0).max(100) }),
  z.object({ kind: z.literal('set_position'), value: z.number().min(0).max(100) }),
  z.object({ kind: z.literal('stop') }),
  z.object({ kind: z.literal('open') }),
  z.object({ kind: z.literal('close') }),
  z.object({ kind: z.literal('open_close') }),
]);

app.post<{ Params: { id: string } }>('/v1/devices/:id/command', async (req) => {
  const { store, sync } = services();
  const userId = await requireUser(req);
  const command = commandSchema.parse(req.body);
  const device = await store.device(req.params.id);
  if (!device) throw new HttpError(404, 'device_not_found');
  const role = await store.role(userId, device.home_id);
  if (!role || role === 'guest') throw new HttpError(403, 'forbidden');

  const integration = await store.integration(device.integration_id);
  if (!integration) throw new HttpError(409, 'integration_not_connected');
  const tokens = await sync.tokensFor(integration, integration.ciphertext);
  try {
    await connectors[device.provider].execute(tokens, device.external_id, command);
  } catch (e) {
    app.log.warn({ err: e, device: device.id }, 'command failed');
    throw new HttpError(502, 'provider_command_failed');
  }
  await store.logEvent({ homeId: device.home_id, deviceId: device.id, kind: 'command', payload: command, actor: userId });
  sync.syncSoon(integration.id);
  return { ok: true };
});

// ───────────────────────── Start ─────────────────────────

if (sync) sync.start();
else app.log.warn('Hub w trybie diagnostycznym: brak SUPABASE_URL / SUPABASE_SECRET_KEY / ENCRYPTION_KEY');

await app.listen({ port: config.PORT, host: config.HOST });
