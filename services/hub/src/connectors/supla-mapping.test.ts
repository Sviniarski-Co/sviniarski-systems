import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mapSuplaChannel, suplaActionFor, suplaColorToHex } from './supla-mapping.ts';

const ch = (fn: string, state: Record<string, unknown>, extra: Record<string, unknown> = {}) =>
  mapSuplaChannel({ id: 1, caption: 'X', connected: true, function: { name: fn }, state, ...extra })!;

test('garaż ze sparowanym czujnikiem', () => {
  const d = ch('CONTROLLINGTHEGARAGEDOOR', { hi: true }, { param2: 55 });
  assert.equal(d.type, 'garage_door');
  assert.deepEqual(d.state, { kind: 'garage', closed: true, hasSensor: true, sensorId: '55' });
  assert.ok(d.capabilities.includes('step'));
});

test('brama bez czujnika – stan nieznany', () => {
  const d = ch('CONTROLLINGTHEGATE', {}, { param2: 0 });
  assert.equal(d.state.hasSensor, false);
  assert.equal(d.state.closed, undefined);
});

test('brama z czujnikiem częściowego otwarcia', () => {
  const d = ch('CONTROLLINGTHEGATE', { hi: false, partial_hi: true }, { param2: 3 });
  assert.equal(d.state.closed, false);
  assert.equal(d.state.partiallyClosed, true);
});

test('powiązania kanałów: sterownik ↔ czujnik otwarcia', () => {
  const gate = ch('CONTROLLINGTHEGATE', { hi: true }, { param1: 500, param2: 7, param3: 8 });
  assert.equal(gate.state.sensorId, '7');
  assert.equal(gate.state.partialSensorId, '8');
  assert.equal(ch('OPENINGSENSOR_GATE', { hi: true }, { param1: 1 }).state.controlsId, '1');
  assert.equal(ch('OPENINGSENSOR_WINDOW', { hi: true }).state.controlsId, undefined);
});

test('roleta: czasy otwarcia i zamknięcia z konfiguracji Supli', () => {
  const r = ch('CONTROLLINGTHEROLLERSHUTTER', { shut: 30 }, { param1: 250, param3: 230 });
  assert.equal(r.state.openingTimeMs, 25000);
  assert.equal(r.state.closingTimeMs, 23000);
});

test('czujniki otwarcia z rodzajem', () => {
  assert.deepEqual(ch('OPENINGSENSOR_GARAGEDOOR', { hi: false }).state, { kind: 'garage', closed: false });
  assert.equal(ch('OPENINGSENSOR_WINDOW', { hi: true }).state.kind, 'window');
  assert.equal(ch('NOLIQUIDSENSOR', { hi: true }).state.detected, true);
});

test('licznik energii – wszystkie fazy i sumy', () => {
  const d = ch('ELECTRICITYMETER', {
    totalCost: 120.5,
    pricePerUnit: 0.9,
    currency: 'PLN',
    phases: [
      { number: 1, voltage: 230.1, current: 1.2, powerActive: 250.5, powerReactive: 10, powerApparent: 260, powerFactor: 0.96, frequency: 50, totalForwardActiveEnergy: 100.25, totalReverseActiveEnergy: 1 },
      { number: 2, voltage: 229, current: 0.5, powerActive: 100, totalForwardActiveEnergy: 50, totalReverseActiveEnergy: 0 },
      { number: 3, voltage: 231, current: 0, powerActive: 0, totalForwardActiveEnergy: 25.5, totalReverseActiveEnergy: 0 },
    ],
  });
  assert.equal(d.type, 'energy_meter');
  assert.equal(d.state.power, 350.5);
  assert.equal(d.state.energy, 175.75);
  assert.equal(d.state.energyReverse, 1);
  assert.equal(d.state.cost, 120.5);
  assert.equal(d.state.currency, 'PLN');
  const phases = d.state.phases as Array<Record<string, number>>;
  assert.equal(phases.length, 3);
  assert.equal(phases[0].voltage, 230.1);
  assert.equal(phases[0].powerFactor, 0.96);
});

test('liczniki impulsowe (gaz, woda)', () => {
  const d = ch('IC_GASMETER', { counter: 12345, calculatedValue: 123.45, unit: 'm³', totalCost: 300, currency: 'PLN', impulsesPerUnit: 100 });
  assert.equal(d.type, 'counter');
  assert.equal(d.state.kind, 'gas');
  assert.equal(d.state.value, 123.45);
  assert.equal(d.state.unit, 'm³');
});

test('RGB – kolor i jasność koloru', () => {
  const d = ch('DIMMERANDRGBLIGHTING', { color: '0xff8800', color_brightness: 40, brightness: 0 });
  assert.equal(d.type, 'rgb_light');
  assert.equal(d.state.color, '#FF8800');
  assert.equal(d.state.on, true);
  assert.equal(suplaColorToHex(16746496), '#FF8800');
});

test('czujniki wartości z jednostką', () => {
  const d = ch('WINDSENSOR', { value: 4.2 });
  assert.equal(d.state.value, 4.2);
  assert.equal(d.state.unit, 'm/s');
});

test('nieznana funkcja – surowy stan zamiast utraty danych', () => {
  const d = ch('HVAC_THERMOSTAT', { mode: 'HEAT', temperatureSetpoint: 21, connected: true });
  assert.equal(d.type, 'other');
  assert.deepEqual(d.state.raw, { mode: 'HEAT', temperatureSetpoint: 21 });
});

test('sceny Supli nie są urządzeniami', () => {
  assert.equal(mapSuplaChannel({ id: 9, function: { name: 'SCENE' } }), null);
});

test('akcje krokowe i kolor', () => {
  assert.deepEqual(suplaActionFor({ kind: 'open_close' }), { action: 'OPEN_CLOSE' });
  assert.deepEqual(suplaActionFor({ kind: 'open' }), { action: 'OPEN' });
  assert.deepEqual(suplaActionFor({ kind: 'step_by_step' }), { action: 'STEP_BY_STEP' });
  assert.deepEqual(suplaActionFor({ kind: 'up_or_stop' }), { action: 'UP_OR_STOP' });
  assert.deepEqual(suplaActionFor({ kind: 'set_color', color: '#00ff00', value: 70 }), {
    action: 'SET_RGBW_PARAMETERS',
    color: '0x00FF00',
    color_brightness: 70,
  });
});
