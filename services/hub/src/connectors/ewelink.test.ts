import { test } from 'node:test';
import assert from 'node:assert/strict';
import { EwelinkConnector, ewelinkSign, mapEwelinkThing, mergeEwelinkParams } from './ewelink.ts';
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

test('temperatura: termostat TH, Zigbee ×100, głowica TRVZB ×10, brak czujnika', () => {
  const grzejnik = mapEwelinkThing({ deviceid: 'G1', name: 'Grzejniki', online: true, params: { switch: 'on', currentTemperature: '22.4', currentHumidity: '41' }, extra: { uiid: 181 } });
  assert.equal(grzejnik[0].type, 'thermostat');
  assert.deepEqual(grzejnik[0].capabilities, ['on_off', 'temperature', 'humidity']);
  assert.deepEqual(grzejnik[0].state, { on: true, temperature: 22.4, humidity: 41 });

  // Ten sam sterownik z kanałami (switches) i liczbą zamiast tekstu.
  const ch = mapEwelinkThing({ deviceid: 'G2', name: 'Podłoga', online: true, params: { switches: [{ switch: 'off', outlet: 0 }], temperature: 19 }, extra: { uiid: 15 } });
  assert.equal(ch[0].type, 'thermostat');
  assert.equal(ch[0].state.temperature, 19);

  // Czujnik odłączony: TH zgłasza 0 / "unavailable" → bez temperatury, zwykły przełącznik.
  const bez = mapEwelinkThing({ deviceid: 'G3', name: 'Bojler', online: true, params: { switch: 'off', currentTemperature: 'unavailable' }, extra: { uiid: 1 } });
  assert.equal(bez[0].type, 'switch');
  assert.deepEqual(bez[0].state, { on: false });

  const zigbee = mapEwelinkThing({ deviceid: 'Z1', name: 'Salon', online: true, params: { temperature: '2155', humidity: '5211', battery: 90 }, extra: { uiid: 1770 } });
  assert.equal(zigbee[0].type, 'thermometer');
  assert.deepEqual(zigbee[0].state, { temperature: 21.6, humidity: 52, battery: 90 });

  const trv = mapEwelinkThing({ deviceid: 'T1', name: 'Głowica', online: true, params: { temperature: 205, curTargetTemp: 220 }, extra: { uiid: 7017 } });
  assert.equal(trv[0].type, 'thermometer');
  assert.deepEqual(trv[0].state, { temperature: 20.5, targetTemperature: 22 });

  // Wielokanałowy z czujnikiem: temperatura przy każdym kanale.
  const dual = mapEwelinkThing({ deviceid: 'D1', name: 'Grzałki', online: true, params: { switches: [{ switch: 'on', outlet: 0 }, { switch: 'off', outlet: 1 }], temperature: '23.0' }, extra: { uiid: 2 } });
  assert.deepEqual(dual.map((d) => [d.externalId, d.state.on, d.state.temperature]), [['D1:0', true, 23], ['D1:1', false, 23]]);
});

test('zmiana z WebSocket: kanały łączone po outlet', () => {
  const prev = { switches: [{ switch: 'off', outlet: 0 }, { switch: 'off', outlet: 1 }], currentTemperature: '20' };
  assert.deepEqual(mergeEwelinkParams(prev, { switches: [{ switch: 'on', outlet: 1 }] }), {
    switches: [{ switch: 'off', outlet: 0 }, { switch: 'on', outlet: 1 }],
    currentTemperature: '20',
  });
  assert.deepEqual(mergeEwelinkParams({ switch: 'off', currentTemperature: '20' }, { currentTemperature: '21.5' }), { switch: 'off', currentTemperature: '21.5' });
});

test('WebSocket: adres z dispatch i wiadomość logowania', async () => {
  let seen: { url: string; auth?: string } | undefined;
  const fakeFetch = (async (url: string, init?: RequestInit) => {
    seen = { url, auth: (init?.headers as Record<string, string>)?.authorization };
    return Response.json({ error: 0, reason: 'ok', domain: 'eu-pconnect3.coolkit.cc', IP: '1.2.3.4', port: 8080 });
  }) as typeof fetch;
  const c = new EwelinkConnector(config, fakeFetch);
  const tokens = { accessToken: 'at', extra: { region: 'eu' } };
  assert.equal(await c.websocketUrl(tokens), 'wss://eu-pconnect3.coolkit.cc:8080/api/ws');
  assert.deepEqual(seen, { url: 'https://eu-dispa.coolkit.cc/dispatch/app', auth: 'Bearer at' });
  const hs = JSON.parse(c.handshake(tokens, 'KEY', 1_700_000_000_123));
  assert.equal(hs.action, 'userOnline');
  assert.equal(hs.version, 8);
  assert.equal(hs.at, 'at');
  assert.equal(hs.apikey, 'KEY');
  assert.equal(hs.appid, 'APP');
  assert.equal(hs.ts, 1_700_000_000);
  assert.equal(hs.sequence, '1700000000123');
  assert.match(hs.nonce, /^[a-zA-Z0-9]{8}$/);
});
