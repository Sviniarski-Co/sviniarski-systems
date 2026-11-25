import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  SuplaConnector,
  mapSuplaChannel,
  serverFromPersonalToken,
  suplaActionFor,
} from './supla.ts';
import type { Config } from '../config.ts';

const exampleToken =
  'MjJjY2M2ZGZjZWZmZmUwZTM2ZDJlOTA1MDcxMTE4YjYwNTk5ODQ4ZDZmZjQyYTM0NzY3ZDBhODQzOTBmNDkwZg.aHR0cHM6Ly9zdnIzLnN1cGxhLm9yZw==';

test('adres serwera z tokenu osobistego', () => {
  assert.equal(serverFromPersonalToken(exampleToken), 'https://svr3.supla.org');
  assert.throws(() => serverFromPersonalToken('bez-kropki'));
  const evil = 'abc.' + Buffer.from('http://evil.local/x').toString('base64');
  assert.throws(() => serverFromPersonalToken(evil));
});

test('mapowanie przełącznika światła', () => {
  const d = mapSuplaChannel({
    id: 12,
    caption: 'Salon',
    connected: true,
    function: { name: 'LIGHTSWITCH' },
    state: { on: true, connected: true },
  });
  assert.deepEqual(d, {
    externalId: '12',
    name: 'Salon',
    type: 'light',
    capabilities: ['on_off'],
    online: true,
    state: { on: true },
  });
});

test('roleta: shut → position (procent otwarcia)', () => {
  const d = mapSuplaChannel({
    id: 5,
    function: { name: 'CONTROLLINGTHEROLLERSHUTTER', caption: 'Roleta' },
    state: { shut: 30, connected: true },
  });
  assert.equal(d?.type, 'roller_shutter');
  assert.equal(d?.state.position, 70);
  assert.equal(d?.name, 'Roleta');
  assert.equal(d?.online, true);
});

test('termometr i licznik energii', () => {
  const t = mapSuplaChannel({
    id: 1,
    function: { name: 'HUMIDITYANDTEMPERATURE' },
    state: { temperature: 21.5, humidity: 44 },
  });
  assert.deepEqual(t?.state, { temperature: 21.5, humidity: 44 });

  const m = mapSuplaChannel({
    id: 2,
    function: { name: 'ELECTRICITYMETER' },
    state: { phases: [{ powerActive: 100 }, { powerActive: 50.5 }] },
  });
  assert.equal(m?.state.power, 150.5);
});

test('pomija kanały bez funkcji i ukryte', () => {
  assert.equal(mapSuplaChannel({ id: 1, function: { name: 'NONE' } }), null);
  assert.equal(mapSuplaChannel({ id: 1, hidden: true, function: { name: 'LIGHTSWITCH' } }), null);
});

test('komendy → akcje Supli', () => {
  assert.deepEqual(suplaActionFor({ kind: 'toggle' }), { action: 'TOGGLE' });
  assert.deepEqual(suplaActionFor({ kind: 'set_position', value: 40 }), {
    action: 'REVEAL_PARTIALLY',
    percentage: 40,
  });
  assert.deepEqual(suplaActionFor({ kind: 'set_position', value: 100 }), { action: 'REVEAL' });
  assert.deepEqual(suplaActionFor({ kind: 'set_brightness', value: 140 }), {
    action: 'SET_RGBW_PARAMETERS',
    brightness: 100,
  });
});

test('domyślny fetch działa jak na Cloudflare Workers (bez „Illegal invocation”)', async () => {
  const original = globalThis.fetch;
  // Workers rzuca błąd, gdy fetch dostaje inny `this` niż globalny.
  globalThis.fetch = function (this: unknown) {
    if (this !== undefined && this !== globalThis) throw new TypeError('Illegal invocation');
    return Promise.resolve(Response.json([]));
  } as typeof fetch;
  try {
    const c = new SuplaConnector({} as Config);
    assert.deepEqual(await c.listDevices(c.fromPersonalToken(exampleToken)), []);
  } finally {
    globalThis.fetch = original;
  }
});

test('listDevices i execute wołają właściwe adresy', async () => {
  const calls: Array<{ url: string; init?: RequestInit }> = [];
  const fakeFetch = (async (url: string, init?: RequestInit) => {
    calls.push({ url, init });
    if (init?.method === 'PATCH') return new Response(null, { status: 202 });
    return Response.json([
      { id: 7, caption: 'Gniazdko', connected: true, function: { name: 'POWERSWITCH' }, state: { on: false } },
    ]);
  }) as typeof fetch;

  const c = new SuplaConnector({} as Config, fakeFetch);
  const tokens = c.fromPersonalToken(exampleToken);
  const devices = await c.listDevices(tokens);
  assert.equal(devices.length, 1);
  assert.equal(devices[0].type, 'socket');
  assert.equal(calls[0].url, 'https://svr3.supla.org/api/v2.3.0/channels?include=state,connected,iodevice');

  await c.execute(tokens, '7', { kind: 'turn_on' });
  assert.equal(calls[1].url, 'https://svr3.supla.org/api/v2.3.0/channels/7');
  assert.equal(calls[1].init?.body, JSON.stringify({ action: 'TURN_ON' }));
  assert.equal(
    (calls[1].init?.headers as Record<string, string>).authorization,
    `Bearer ${exampleToken}`,
  );
});
