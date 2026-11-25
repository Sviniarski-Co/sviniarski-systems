import { test } from 'node:test';
import assert from 'node:assert/strict';
import { EwelinkConnector, ewelinkSign, mapEwelinkThing } from './ewelink.ts';
import type { Config } from '../config.ts';

const config = { EWELINK_APP_ID: 'APP', EWELINK_APP_SECRET: 'abc', EWELINK_REGION: 'eu' } as Config;

test('podpis zgodny z przykładem z dokumentacji eWeLink', () => {
  // en/OAuth2.0.md: clientId=ABC, seq=123, secret=abc
  assert.equal(ewelinkSign('abc', 'ABC_123'), 'v1+mfNY2ukxswM8sZOTg99srZsVnUVv9DGXeav1096M=');
});

test('strona zgody: wszystkie wymagane parametry', () => {
  const url = new URL(new EwelinkConnector(config).authorizeUrl('st', 'https://hub/cb'));
  assert.equal(url.origin + url.pathname, 'https://c2ccdn.coolkit.cc/oauth/index.html');
  const p = url.searchParams;
  assert.equal(p.get('clientId'), 'APP');
  assert.equal(p.get('authorization'), ewelinkSign('abc', `APP_${p.get('seq')}`));
  assert.equal(p.get('redirectUrl'), 'https://hub/cb');
  assert.equal(p.get('grantType'), 'authorization_code');
  assert.equal(p.get('state'), 'st');
  assert.match(p.get('nonce') ?? '', /^[a-zA-Z0-9]{8}$/);
});

test('wymiana kodu: region z powrotu, podpis treści, token', async () => {
  let seen: { url: string; auth: string; body: string } | undefined;
  const fakeFetch = (async (url: string, init?: RequestInit) => {
    seen = { url, auth: (init?.headers as Record<string, string>).authorization, body: String(init?.body) };
    return Response.json({ error: 0, data: { accessToken: 'at', refreshToken: 'rt', atExpiredTime: 1, rtExpiredTime: 2 } });
  }) as typeof fetch;
  const t = await new EwelinkConnector(config, fakeFetch).exchangeCode('c1', 'https://hub/cb', { region: 'as' });
  assert.equal(seen?.url, 'https://as-apia.coolkit.cc/v2/user/oauth/token');
  assert.equal(seen?.auth, `Sign ${ewelinkSign('abc', seen!.body)}`);
  assert.deepEqual(JSON.parse(seen!.body), { code: 'c1', redirectUrl: 'https://hub/cb', grantType: 'authorization_code' });
  assert.deepEqual(t, { accessToken: 'at', refreshToken: 'rt', expiresAt: 1, extra: { region: 'as' } });
});

test('mapowanie: jednokanałowy, wielokanałowy, czujnik TH', () => {
  const single = mapEwelinkThing({ deviceid: 'A1', name: 'Lampa', online: true, params: { switch: 'on' }, extra: { uiid: 1 } });
  assert.deepEqual(single, [{ externalId: 'A1', name: 'Lampa', type: 'switch', capabilities: ['on_off'], online: true, state: { on: true } }]);

  // 2-kanałowy zgłasza 4 „switches” — pokazujemy tylko 2.
  const dual = mapEwelinkThing({
    deviceid: 'B2',
    name: 'Brama',
    online: false,
    params: { switches: [{ switch: 'off', outlet: 0 }, { switch: 'on', outlet: 1 }, { switch: 'off', outlet: 2 }, { switch: 'off', outlet: 3 }] },
    extra: { uiid: 7 },
  });
  assert.deepEqual(dual.map((d) => [d.externalId, d.name, d.state.on, d.online]), [
    ['B2:0', 'Brama – 1', false, false],
    ['B2:1', 'Brama – 2', true, false],
  ]);

  const th = mapEwelinkThing({ deviceid: 'C3', name: 'TH', online: true, params: { switch: 'off', currentTemperature: '21.5', currentHumidity: 'unavailable' }, extra: { uiid: 15 } });
  assert.deepEqual(th[0].capabilities, ['on_off', 'temperature']);
  assert.deepEqual(th[0].state, { on: false, temperature: 21.5 });

  assert.deepEqual(mapEwelinkThing({ name: 'bez id' }), []);
});

test('sterowanie: kanał → switches z outlet; przełącz czyta stan', async () => {
  const calls: Array<{ url: string; method: string; body?: unknown }> = [];
  const fakeFetch = (async (url: string, init?: RequestInit) => {
    calls.push({ url, method: init?.method ?? 'GET', body: init?.body ? JSON.parse(String(init.body)) : undefined });
    if (url.includes('/v2/device/thing/status?')) return Response.json({ error: 0, data: { params: { switches: [{ switch: 'on', outlet: 1 }] } } });
    return Response.json({ error: 0, data: {} });
  }) as typeof fetch;
  const c = new EwelinkConnector(config, fakeFetch);
  const tokens = { accessToken: 'at', extra: { region: 'eu' } };
  await c.execute(tokens, 'B2:1', { kind: 'toggle' });
  assert.equal(calls[0].method, 'GET');
  assert.deepEqual(calls[1], {
    url: 'https://eu-apia.coolkit.cc/v2/device/thing/status',
    method: 'POST',
    body: { type: 1, id: 'B2', params: { switches: [{ switch: 'off', outlet: 1 }] } },
  });
  await c.execute(tokens, 'A1', { kind: 'turn_on' });
  assert.deepEqual((calls[2].body as { params: unknown }).params, { switch: 'on' });

  const offline = (async () => Response.json({ error: 30022, msg: 'offline' })) as unknown as typeof fetch;
  await assert.rejects(() => new EwelinkConnector(config, offline).execute(tokens, 'A1', { kind: 'turn_off' }), /30022/);
});
