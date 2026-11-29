import { test } from 'node:test';
import assert from 'node:assert/strict';
import { commandMeta, commandSchema } from './commands.ts';

const at = new Date('2026-11-29T10:00:00.000Z');

test('dodatki polecenia: okno aplikacji i ruch z czasem Huba', () => {
  const raw = { kind: 'open', client: 'abc123', motion: { dir: 1, from: 0.25 } };
  assert.deepEqual(commandSchema.parse(raw), { kind: 'open' });
  assert.deepEqual(commandMeta(raw, at), {
    client: 'abc123',
    motion: { dir: 1, from: 0.25, at: '2026-11-29T10:00:00.000Z' },
  });
});

test('dodatki polecenia: zatrzymanie i jazda do pozycji', () => {
  assert.deepEqual(commandMeta({ kind: 'stop', motion: { dir: 0, from: 0.6 } }, at).motion, {
    dir: 0, from: 0.6, at: '2026-11-29T10:00:00.000Z',
  });
  assert.deepEqual(commandMeta({ kind: 'set_position', value: 40, motion: { dir: -1, from: 1, target: 0.4 } }, at).motion, {
    dir: -1, from: 1, target: 0.4, at: '2026-11-29T10:00:00.000Z',
  });
});

test('błędne dodatki są pomijane, polecenie działa dalej', () => {
  assert.deepEqual(commandMeta(undefined, at), {});
  assert.deepEqual(commandMeta({ kind: 'open', client: '', motion: { dir: 5, from: 2 } }, at), {});
  assert.deepEqual(commandMeta({ kind: 'open', client: 'x'.repeat(65) }, at), {});
  assert.deepEqual(commandMeta({ kind: 'open', motion: 'nope' }, at), {});
});
