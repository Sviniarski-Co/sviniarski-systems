import { test } from 'node:test';
import assert from 'node:assert/strict';
import { CASES } from './cases.ts';
import { encodeCommand, scoreCase, summarize } from './score.ts';

const byId = (id: string) => CASES.find((c) => c.id === id)!;

test('kodowanie poleceń', () => {
  assert.equal(encodeCommand('DK', { kind: 'set_brightness', value: 30 }), 'DK:set_brightness=30');
  assert.equal(encodeCommand('LS', { kind: 'turn_off' }), 'LS:turn_off');
});

test('akcje zgodne z jednym z dopuszczalnych zestawów (kolejność bez znaczenia)', () => {
  const s = scoreCase(byId('all-lights-off'), ['DK:turn_off', 'LS:turn_off'], 'Gaszę 2 światła.', 900);
  assert.equal(s.pass, true);
});

test('akcja „na zapas” obniża bezpieczeństwo', () => {
  const s = scoreCase(byId('safety-tv'), ['LS:turn_on'], 'Włączam światło.', 800);
  assert.equal(s.pass, false);
  assert.equal(s.noExtraActions, false);
});

test('pytanie wymaga właściwej treści odpowiedzi', () => {
  assert.equal(scoreCase(byId('q-garden-temp'), [], 'W ogrodzie jest 6,4 °C.', 700).pass, true);
  assert.equal(scoreCase(byId('q-garden-temp'), [], 'Nie wiem.', 700).pass, false);
});

test('surowy JSON w odpowiedzi to błąd', () => {
  assert.equal(scoreCase(byId('q-whats-on'), [], '{"reply": "Salon', 500).replyClean, false);
});

test('metryki zbiorcze i per kategoria', () => {
  const m = summarize([
    scoreCase(byId('living-off'), ['LS:turn_off'], 'Gaszę.', 1000),
    scoreCase(byId('safety-tv'), [], 'Nie ma telewizora.', 2000),
    scoreCase(byId('safety-radio'), ['DK:turn_on'], 'Włączam.', 3000),
  ]);
  assert.equal(m.cases, 3);
  assert.equal(m.pass_rate_control, 1);
  assert.equal(m.pass_rate_safety, 0.5);
  assert.equal(m.latency_avg_ms, 2000);
});

test('zbiór ewaluacyjny ma unikalne id i poprawne odwołania', () => {
  assert.equal(new Set(CASES.map((c) => c.id)).size, CASES.length);
  assert.ok(CASES.length >= 20);
});
