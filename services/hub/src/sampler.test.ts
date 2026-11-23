import { test } from 'node:test';
import assert from 'node:assert/strict';
import { demoBackfill, demoMeterStep, sampleValues } from './sampler.ts';

test('próbki licznika energii z fazami', () => {
  const v = sampleValues('energy_meter', {
    power: 900, energy: 100.5, cost: 90,
    phases: [{ voltage: 230, current: 2, power: 460 }, { voltage: 231, current: 1, power: 230 }],
    currency: 'PLN',
  });
  assert.deepEqual(v, { power: 900, energy: 100.5, cost: 90, voltage1: 230, current1: 2, power1: 460, voltage2: 231, current2: 1, power2: 230 });
});

test('brak wartości liczbowych = brak próbki', () => {
  assert.equal(sampleValues('sensor', { closed: true }), null);
  assert.deepEqual(sampleValues('thermometer', { temperature: 21.5 }), { temperature: 21.5 });
});

test('licznik demo rośnie, fazy sumują się do mocy', () => {
  const s = demoMeterStep({ energy: 10, cost: 0, pricePerUnit: 1, phases: [{}, {}, {}] }, 60, () => 0.5);
  assert.ok((s.energy as number) > 10);
  const sum = (s.phases as Array<{ power: number }>).reduce((a, p) => a + p.power, 0);
  assert.ok(Math.abs(sum - (s.power as number)) <= 2);
});

test('historia demo: 7 dni co 15 minut', () => {
  const rows = demoBackfill('energy_meter', { energy: 5000 }, Date.UTC(2026, 10, 24));
  assert.equal(rows.length, 7 * 24 * 4);
  assert.ok(rows.at(-1)!.values.energy > rows[0].values.energy);
});

test('historia demo kończy się na bieżącym stanie licznika', () => {
  const rows = demoBackfill('energy_meter', { energy: 15234.5 }, Date.UTC(2026, 10, 24));
  assert.ok(Math.abs(rows.at(-1)!.values.energy - 15234.5) < 0.01);
});
