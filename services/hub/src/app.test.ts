import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createApp } from './app.ts';

const app = createApp({ limiter: () => ({ allow: async () => true }) });
const env = { CORS_ORIGINS: 'https://systems.sviniarskico.com', SUPLA_CLIENT_ID: '' };
const ctx = { waitUntil() {}, passThroughOnException() {}, props: {} } as unknown as ExecutionContext;
const call = (path: string, init?: RequestInit, e: Record<string, unknown> = env) =>
  app.fetch(new Request(`http://hub.test${path}`, init), e, ctx);

test('health bez konfiguracji: tryb diagnostyczny', async () => {
  const res = await call('/health');
  assert.equal(res.status, 200);
  const body = (await res.json()) as Record<string, unknown>;
  assert.equal(body.status, 'ok');
  assert.equal(body.ready, false);
  // Pusta zmienna (SUPLA_CLIENT_ID=) to brak konfiguracji, nie błąd.
  assert.deepEqual(body.oauth, { supla: false, ewelink: false, imou: false, demo: true });
});

test('CORS: tylko aplikacja z listy', async () => {
  const preflight = (origin: string) =>
    call('/v1/me', {
      method: 'OPTIONS',
      headers: { origin, 'access-control-request-method': 'GET', 'access-control-request-headers': 'authorization' },
    });
  const ok = await preflight('https://systems.sviniarskico.com');
  assert.equal(ok.headers.get('access-control-allow-origin'), 'https://systems.sviniarskico.com');
  assert.match(ok.headers.get('access-control-allow-headers') ?? '', /authorization/i);
  const evil = await preflight('https://evil.example');
  assert.equal(evil.headers.get('access-control-allow-origin'), null);
});

test('bez Supabase endpointy zwracają 503, nieznane ścieżki 404', async () => {
  assert.equal((await call('/v1/me')).status, 503);
  const res = await call('/nope');
  assert.equal(res.status, 404);
  assert.deepEqual(await res.json(), { error: 'not_found' });
});

test('z konfiguracją: brak tokenu = 401, nieznany dostawca = 404', async () => {
  const configured = {
    ...env,
    SUPABASE_URL: 'https://example.supabase.co',
    SUPABASE_SECRET_KEY: 'x',
    ENCRYPTION_KEY: Buffer.alloc(32).toString('base64'),
  };
  assert.equal((await call('/v1/me', undefined, configured)).status, 401);
  assert.equal((await call('/v1/integrations/hue/authorize', undefined, configured)).status, 404);
});
