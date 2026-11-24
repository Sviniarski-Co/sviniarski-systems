import { test } from 'node:test';
import assert from 'node:assert/strict';
import { conditionsMet, inTimeWindow, localMinutes, runAutomation, stateMatches } from './automations.ts';
import type { DeviceRow, SceneRow, Store } from './store.ts';
import type { SyncService } from './sync.ts';
import type { Connector, Provider } from './connectors/types.ts';

test('okno czasowe, także przez północ', () => {
  assert.equal(inTimeWindow('08:00', '22:00', 9 * 60), true);
  assert.equal(inTimeWindow('08:00', '22:00', 22 * 60), false);
  assert.equal(inTimeWindow('22:00', '06:00', 23 * 60), true);
  assert.equal(inTimeWindow('22:00', '06:00', 5 * 60 + 59), true);
  assert.equal(inTimeWindow('22:00', '06:00', 12 * 60), false);
});

test('czas lokalny w Warszawie (zima UTC+1, lato UTC+2)', () => {
  assert.equal(localMinutes(new Date('2026-11-25T21:00:00Z')), 22 * 60);
  assert.equal(localMinutes(new Date('2026-07-01T21:00:00Z')), 23 * 60);
});

test('porównania stanu jak w bazie', () => {
  assert.equal(stateMatches({ on: true }, 'on', 'eq', true), true);
  assert.equal(stateMatches({ on: false }, 'on', 'eq', true), false);
  assert.equal(stateMatches({ temperature: 17.5 }, 'temperature', 'lt', 18), true);
  assert.equal(stateMatches({ temperature: '17' }, 'temperature', 'lt', 18), false);
  assert.equal(stateMatches({}, 'power', 'gt', 100), false);
});

test('warunek urządzenia z innego domu nie przechodzi', async () => {
  const dev = async (id: string) => (id === 'd1' ? { home_id: 'h1', state: { closed: true } } : { home_id: 'h2', state: { closed: true } });
  const cond = (id: string) => [{ type: 'device' as const, device_id: id, key: 'closed', op: 'eq' as const, value: true }];
  assert.equal(await conditionsMet(cond('d1'), new Date(), dev, 'h1'), true);
  assert.equal(await conditionsMet(cond('d2'), new Date(), dev, 'h1'), false);
});

function fakeStore() {
  const devices: Record<string, DeviceRow> = {
    lamp: { id: 'lamp', home_id: 'h1', integration_id: 'i', provider: 'demo', external_id: 'x', name: 'Lampa', type: 'light', state: { on: false } },
    foreign: { id: 'foreign', home_id: 'h2', integration_id: 'i', provider: 'demo', external_id: 'y', name: 'Obca', type: 'light', state: {} },
  };
  const scenes: Record<string, SceneRow> = {
    night: { id: 'night', home_id: 'h1', name: 'Noc', actions: [{ device_id: 'lamp', command: { kind: 'turn_off' } }] },
  };
  const events: unknown[] = [];
  const store = {
    device: async (id: string) => devices[id] ?? null,
    scene: async (id: string) => scenes[id] ?? null,
    updateDeviceState: async (id: string, state: Record<string, unknown>) => {
      devices[id].state = state;
    },
    logEvent: async (e: unknown) => {
      events.push(e);
    },
  } as unknown as Store;
  return { store, devices, events };
}

const deps = (store: Store) => ({
  store,
  sync: {} as SyncService,
  connectors: {} as Record<Provider, Connector>,
  log: { info() {}, warn() {}, error() {} },
});

test('automatyzacja: polecenia, sceny, obce urządzenie odrzucone, wpis w historii', async () => {
  const { store, devices, events } = fakeStore();
  const r = await runAutomation(
    {
      id: 'a1', home_id: 'h1', name: 'Wieczór', reason: 'schedule', conditions: [],
      actions: [
        { type: 'device', device_id: 'lamp', command: { kind: 'turn_on' } },
        { type: 'device', device_id: 'foreign', command: { kind: 'turn_on' } },
        { type: 'nonsense' },
      ],
    },
    deps(store),
  );
  assert.deepEqual(r, { skipped: false, total: 2, failed: 1 });
  assert.equal(devices.lamp.state.on, true);
  assert.deepEqual((events[0] as { kind: string }).kind, 'automation_run');

  const s = await runAutomation(
    { id: 'a2', home_id: 'h1', name: 'Noc', reason: 'device', conditions: [], actions: [{ type: 'scene', scene_id: 'night' }] },
    deps(store),
  );
  assert.equal(s.failed, 0);
  assert.equal(devices.lamp.state.on, false);
});

test('automatyzacja poza oknem czasowym nic nie robi', async () => {
  const { store, devices, events } = fakeStore();
  const r = await runAutomation(
    {
      id: 'a3', home_id: 'h1', name: 'Tylko w dzień', reason: 'device',
      conditions: [{ type: 'time_between', from: '08:00', to: '20:00' }],
      actions: [{ type: 'device', device_id: 'lamp', command: { kind: 'turn_on' } }],
    },
    { ...deps(store), now: new Date('2026-11-25T22:30:00Z') },
  );
  assert.equal(r.skipped, true);
  assert.equal(devices.lamp.state.on, false);
  assert.equal(events.length, 0);
});
