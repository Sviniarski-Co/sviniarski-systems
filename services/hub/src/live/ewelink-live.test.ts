import { test } from 'node:test';
import assert from 'node:assert/strict';
import { EwelinkConnector, type EwelinkThing } from '../connectors/ewelink.ts';
import type { UnifiedDevice } from '../connectors/types.ts';
import type { Config } from '../config.ts';
import { EwelinkLiveManager, EwelinkLiveSession, type LiveSocket } from './ewelink-live.ts';

const config = { EWELINK_APP_ID: 'APP', EWELINK_APP_SECRET: 'abc', EWELINK_REGION: 'eu' } as Config;
const quiet = { info() {}, warn() {}, error() {} };

class FakeSocket implements LiveSocket {
  sent: string[] = [];
  closed = false;
  private handlers: Record<string, Array<(e: never) => void>> = {};
  send(data: string) {
    this.sent.push(data);
  }
  close() {
    this.closed = true;
    this.emit('close', {});
  }
  addEventListener(type: string, fn: (e: never) => void) {
    (this.handlers[type] ??= []).push(fn);
  }
  emit(type: string, e: unknown) {
    for (const fn of this.handlers[type] ?? []) fn(e as never);
  }
  message(obj: unknown) {
    this.emit('message', { data: typeof obj === 'string' ? obj : JSON.stringify(obj) });
  }
}

function setup(things: EwelinkThing[]) {
  const socket = new FakeSocket();
  const fakeFetch = (async (url: string) => {
    if (url.includes('/v2/device/thing')) return Response.json({ error: 0, data: { thingList: things.map((t) => ({ itemType: 1, itemData: t })) } });
    if (url.includes('/v2/user/profile')) return Response.json({ error: 0, data: { user: { apikey: 'KEY' } } });
    if (url.includes('/dispatch/app')) return Response.json({ error: 0, domain: 'eu-pconnect3.coolkit.cc', port: 8080 });
    return Response.json({ error: 404 });
  }) as typeof fetch;
  const synced: UnifiedDevice[][] = [];
  const patched: UnifiedDevice[][] = [];
  let opened = '';
  const timers: Array<() => void> = [];
  let closes = 0;
  const session = new EwelinkLiveSession(
    'int-1',
    {
      connector: new EwelinkConnector(config, fakeFetch),
      tokens: async () => ({ accessToken: 'at', extra: { region: 'eu' } }),
      openSocket: async (url) => {
        opened = url;
        return socket;
      },
      syncDevices: async (d) => void synced.push(d),
      patchDevices: async (d) => void patched.push(d),
      log: quiet,
      setInterval: (fn) => timers.push(fn),
      clearInterval: () => {},
    },
    () => closes++,
  );
  return { session, socket, synced, patched, timers, opened: () => opened, closes: () => closes };
}

test('na żywo: zmiana z aplikacji eWeLink trafia do bazy od razu', async () => {
  const t = setup([
    { deviceid: 'G1', name: 'Grzejniki', online: true, params: { switch: 'off', currentTemperature: '20.0' }, extra: { uiid: 181 } },
  ]);
  await t.session.start();
  assert.equal(t.opened(), 'wss://eu-pconnect3.coolkit.cc:8080/api/ws');
  assert.equal(t.synced.length, 1);
  assert.equal(JSON.parse(t.socket.sent[0]).action, 'userOnline');

  t.socket.message({ error: 0, apikey: 'KEY', config: { hb: 1, hbInterval: 145 } });
  assert.equal(t.session.online, true);
  t.timers[0]();
  assert.equal(t.socket.sent.at(-1), 'ping');

  // Włączenie w aplikacji eWeLink.
  t.socket.message({ action: 'update', deviceid: 'G1', apikey: 'KEY', params: { switch: 'on' } });
  // Sam odczyt temperatury.
  t.socket.message({ action: 'update', deviceid: 'G1', apikey: 'KEY', params: { currentTemperature: '21.5' } });
  // Urządzenie traci zasięg.
  t.socket.message({ action: 'sysmsg', deviceid: 'G1', apikey: 'KEY', params: { online: false } });
  // Nieznane urządzenie i śmieci są pomijane.
  t.socket.message({ action: 'update', deviceid: 'X', params: { switch: 'on' } });
  t.socket.message('pong');
  t.socket.message('nie json');
  await t.session.flush();

  assert.deepEqual(
    t.patched.map((d) => [d[0].state.on, d[0].state.temperature, d[0].online]),
    [
      [true, 20, true],
      [true, 21.5, true],
      [true, 21.5, false],
    ],
  );
});

test('na żywo: odrzucone logowanie i zerwane połączenie zamykają sesję', async () => {
  const t = setup([]);
  await t.session.start();
  t.socket.message({ error: 406, apikey: 'KEY' });
  assert.equal(t.session.isClosed, true);
  assert.equal(t.closes(), 1);

  const u = setup([]);
  await u.session.start();
  u.socket.message({ error: 0, config: { hbInterval: 90 } });
  u.socket.emit('close', {});
  assert.equal(u.session.isClosed, true);
  assert.equal(u.closes(), 1);
});

test('menedżer: otwiera brakujące, zamyka zbędne, ponawia z rosnącą przerwą', () => {
  let now = 0;
  const made: EwelinkLiveSession[] = [];
  const m = new EwelinkLiveManager((id, onClose) => {
    const s = new EwelinkLiveSession(id, {} as never, onClose);
    made.push(s);
    return s;
  }, () => now);

  assert.equal(m.reconcile(['a', 'b']).length, 2);
  assert.equal(m.reconcile(['a', 'b']).length, 0); // działają

  made[0].stop(); // 'a' padło od razu → przerwa 15 s
  assert.equal(m.nextRetryIn(), 15_000);
  assert.equal(m.reconcile(['a', 'b']).length, 0);
  now = 15_000;
  const again = m.reconcile(['a', 'b']);
  assert.deepEqual(again.map((s) => s.integrationId), ['a']);

  again[0].stop(); // znowu → 30 s
  assert.equal(m.nextRetryIn(), 30_000);

  // Konto 'b' odłączone → sesja zamknięta i zapomniana.
  m.reconcile(['a']);
  assert.equal(made[1].isClosed, true);
  assert.equal(m.sessions.has('b'), false);
});
