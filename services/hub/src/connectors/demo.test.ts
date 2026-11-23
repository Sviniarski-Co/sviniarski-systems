import { test } from 'node:test';
import assert from 'node:assert/strict';
import { demoDevices, simulate } from './demo.ts';

test('symulacja poleceń', () => {
  assert.deepEqual(simulate({ on: false }, { kind: 'toggle' }), { on: true });
  assert.deepEqual(simulate({ on: true, brightness: 60 }, { kind: 'set_brightness', value: 0 }), { on: false, brightness: 0 });
  assert.deepEqual(simulate({ position: 40 }, { kind: 'set_position', value: 100 }), { position: 100 });
  assert.deepEqual(simulate({ closed: true }, { kind: 'open_close' }), { closed: false });
  assert.deepEqual(simulate({ on: true }, { kind: 'stop' }), { on: true });
});

test('urządzenia demo mają unikalne identyfikatory', () => {
  const ids = new Set(demoDevices.map((d) => d.externalId));
  assert.equal(ids.size, demoDevices.length);
});
