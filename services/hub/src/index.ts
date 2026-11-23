import Fastify, { type FastifyRequest } from 'fastify';
import cors from '@fastify/cors';
import { createClient, type SupabaseClient } from '@supabase/supabase-js';

import { config, corsOrigins } from './config.ts';
import { SuplaConnector } from './connectors/supla.ts';
import { EwelinkConnector } from './connectors/ewelink.ts';
import type { Connector, Provider } from './connectors/types.ts';

const app = Fastify({ logger: { level: 'info' } });
await app.register(cors, { origin: corsOrigins, credentials: true });

const supabase: SupabaseClient | null =
  config.SUPABASE_URL && config.SUPABASE_SECRET_KEY
    ? createClient(config.SUPABASE_URL, config.SUPABASE_SECRET_KEY, {
        auth: { persistSession: false, autoRefreshToken: false },
      })
    : null;

const connectors: Record<Provider, Connector> = {
  supla: new SuplaConnector(config),
  ewelink: new EwelinkConnector(config),
};

/** Weryfikuje token Supabase z nagłówka Authorization i zwraca id użytkownika. */
async function requireUser(req: FastifyRequest): Promise<string> {
  const header = req.headers.authorization ?? '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : '';
  const unauthorized = () =>
    Object.assign(new Error('Unauthorized'), { statusCode: 401 });
  if (!supabase || !token) throw unauthorized();
  const { data, error } = await supabase.auth.getUser(token);
  if (error || !data.user) throw unauthorized();
  return data.user.id;
}

app.get('/health', async () => ({
  status: 'ok',
  version: '0.1.0',
  supabase: Boolean(supabase),
  integrations: Object.fromEntries(
    Object.values(connectors).map((c) => [c.provider, c.isConfigured()]),
  ),
  ai: Boolean(config.ANTHROPIC_API_KEY),
}));

app.get('/v1/me', async (req) => ({ userId: await requireUser(req) }));

/** Faza 2/3: start OAuth — zwraca adres zgody dostawcy. */
app.post<{ Params: { provider: string } }>(
  '/v1/integrations/:provider/connect',
  async (req, reply) => {
    await requireUser(req);
    const connector = connectors[req.params.provider as Provider];
    if (!connector) return reply.code(404).send({ error: 'unknown_provider' });
    if (!connector.isConfigured()) {
      return reply.code(503).send({ error: 'provider_not_configured' });
    }
    return reply.code(501).send({ error: 'not_implemented' });
  },
);

await app.listen({ port: config.PORT, host: config.HOST });
