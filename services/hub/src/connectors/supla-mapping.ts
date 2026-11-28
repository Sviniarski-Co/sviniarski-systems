import type { Capability, Command, DeviceType, UnifiedDevice } from './types.ts';

/**
 * Tłumaczenie kanałów Supli na ujednolicony model — wszystkie funkcje
 * opisane w OpenAPI 2.3.0 i w wiki SUPLA/supla-cloud.
 */

export interface SuplaChannel {
  id: number;
  caption?: string | null;
  hidden?: boolean;
  connected?: boolean;
  param1?: number;
  param2?: number;
  param3?: number;
  function?: { name?: string; caption?: string } | null;
  iodevice?: { name?: string; comment?: string | null } | null;
  state?: Record<string, unknown> | null;
}

interface FunctionSpec {
  type: DeviceType;
  caps: Capability[];
  /** Rodzaj czujnika / urządzenia do opisu w aplikacji. */
  kind?: string;
  /** Jednostka wartości liczbowej (czujniki „value”). */
  unit?: string;
}

const FUNCTIONS: Record<string, FunctionSpec> = {
  // Oświetlenie i zasilanie
  LIGHTSWITCH: { type: 'light', caps: ['on_off'] },
  STAIRCASETIMER: { type: 'light', caps: ['on_off'], kind: 'staircase' },
  POWERSWITCH: { type: 'socket', caps: ['on_off'] },
  DIMMER: { type: 'dimmer', caps: ['on_off', 'brightness'] },
  RGBLIGHTING: { type: 'rgb_light', caps: ['on_off', 'color'] },
  DIMMERANDRGBLIGHTING: { type: 'rgb_light', caps: ['on_off', 'brightness', 'color'] },
  // Rolety i okna dachowe
  CONTROLLINGTHEROLLERSHUTTER: { type: 'roller_shutter', caps: ['position', 'step'], kind: 'roller_shutter' },
  CONTROLLINGTHEROOFWINDOW: { type: 'roller_shutter', caps: ['position', 'step'], kind: 'roof_window' },
  // Bramy, garaże, zamki
  CONTROLLINGTHEGATE: { type: 'gate', caps: ['open_close', 'step'], kind: 'gate' },
  CONTROLLINGTHEGARAGEDOOR: { type: 'garage_door', caps: ['open_close', 'step'], kind: 'garage' },
  CONTROLLINGTHEGATEWAYLOCK: { type: 'lock', caps: ['open_close'], kind: 'gateway' },
  CONTROLLINGTHEDOORLOCK: { type: 'lock', caps: ['open_close'], kind: 'door' },
  // Zawory, termostaty
  VALVEOPENCLOSE: { type: 'valve', caps: ['open_close'] },
  VALVEPERCENTAGE: { type: 'valve', caps: ['value'], kind: 'percentage' },
  THERMOSTAT: { type: 'thermostat', caps: ['on_off'] },
  THERMOSTATHEATPOLHOMEPLUS: { type: 'thermostat', caps: ['on_off'], kind: 'heatpol' },
  // Pomiary
  THERMOMETER: { type: 'thermometer', caps: ['temperature'] },
  HUMIDITY: { type: 'humidity', caps: ['humidity'] },
  HUMIDITYANDTEMPERATURE: { type: 'thermometer', caps: ['temperature', 'humidity'] },
  ELECTRICITYMETER: { type: 'energy_meter', caps: ['power', 'energy'] },
  IC_ELECTRICITYMETER: { type: 'counter', caps: ['counter'], kind: 'electricity' },
  IC_GASMETER: { type: 'counter', caps: ['counter'], kind: 'gas' },
  IC_WATERMETER: { type: 'counter', caps: ['counter'], kind: 'water' },
  IC_HEATMETER: { type: 'counter', caps: ['counter'], kind: 'heat' },
  GENERAL_PURPOSE_MEASUREMENT: { type: 'sensor', caps: ['value'], kind: 'measurement' },
  DEPTHSENSOR: { type: 'sensor', caps: ['value'], kind: 'depth', unit: 'm' },
  DISTANCESENSOR: { type: 'sensor', caps: ['value'], kind: 'distance', unit: 'm' },
  WINDSENSOR: { type: 'sensor', caps: ['value'], kind: 'wind', unit: 'm/s' },
  PRESSURESENSOR: { type: 'sensor', caps: ['value'], kind: 'pressure', unit: 'hPa' },
  RAINSENSOR: { type: 'sensor', caps: ['value'], kind: 'rain', unit: 'l/m²' },
  WEIGHTSENSOR: { type: 'sensor', caps: ['value'], kind: 'weight', unit: 'g' },
  WEATHER_STATION: { type: 'sensor', caps: [], kind: 'weather_station' },
  // Czujniki dwustanowe (hi = zamknięte / wykryte)
  OPENINGSENSOR_GATEWAY: { type: 'sensor', caps: [], kind: 'gateway' },
  OPENINGSENSOR_GATE: { type: 'sensor', caps: [], kind: 'gate' },
  OPENINGSENSOR_GARAGEDOOR: { type: 'sensor', caps: [], kind: 'garage' },
  OPENINGSENSOR_DOOR: { type: 'sensor', caps: [], kind: 'door' },
  OPENINGSENSOR_ROLLERSHUTTER: { type: 'sensor', caps: [], kind: 'roller_shutter' },
  OPENINGSENSOR_ROOFWINDOW: { type: 'sensor', caps: [], kind: 'roof_window' },
  OPENINGSENSOR_WINDOW: { type: 'sensor', caps: [], kind: 'window' },
  MAILSENSOR: { type: 'sensor', caps: [], kind: 'mail' },
  NOLIQUIDSENSOR: { type: 'sensor', caps: [], kind: 'no_liquid' },
  // Pozostałe
  DIGIGLASS_HORIZONTAL: { type: 'other', caps: [], kind: 'digiglass' },
  DIGIGLASS_VERTICAL: { type: 'other', caps: [], kind: 'digiglass' },
  ACTION_TRIGGER: { type: 'other', caps: [], kind: 'action_trigger' },
};

const num = (v: unknown) => (typeof v === 'number' && Number.isFinite(v) ? v : undefined);
const round = (v: number, d = 2) => Math.round(v * 10 ** d) / 10 ** d;

/** "0xFF8800" | 16746496 → "#FF8800" */
export function suplaColorToHex(c: unknown): string | undefined {
  if (typeof c === 'number') return `#${c.toString(16).padStart(6, '0').slice(-6).toUpperCase()}`;
  if (typeof c === 'string') {
    const m = c.match(/^(?:0x|#)?([0-9a-f]{6})$/i);
    if (m) return `#${m[1].toUpperCase()}`;
  }
  return undefined;
}

function meterState(s: Record<string, unknown>) {
  const phases = Array.isArray(s.phases) ? (s.phases as Array<Record<string, unknown>>) : [];
  const out: Record<string, unknown> = {};
  const mapped = phases.map((p, i) => ({
    number: num(p.number) ?? i + 1,
    voltage: num(p.voltage),
    current: num(p.current),
    frequency: num(p.frequency),
    power: num(p.powerActive),
    powerReactive: num(p.powerReactive),
    powerApparent: num(p.powerApparent),
    powerFactor: num(p.powerFactor),
    phaseAngle: num(p.phaseAngle),
    energy: num(p.totalForwardActiveEnergy),
    energyReverse: num(p.totalReverseActiveEnergy),
    energyReactive: num(p.totalForwardReactiveEnergy),
    energyReactiveReverse: num(p.totalReverseReactiveEnergy),
  }));
  if (mapped.length) {
    out.phases = mapped;
    const sum = (k: keyof (typeof mapped)[number]) => {
      const vals = mapped.map((p) => p[k]).filter((v): v is number => typeof v === 'number');
      return vals.length ? round(vals.reduce((a, b) => a + b, 0), 3) : undefined;
    };
    out.power = sum('power');
    out.energy = sum('energy');
    out.energyReverse = sum('energyReverse');
    out.powerReactive = sum('powerReactive');
  }
  if (num(s.totalCost) !== undefined) out.cost = s.totalCost;
  if (num(s.pricePerUnit) !== undefined) out.pricePerUnit = s.pricePerUnit;
  if (typeof s.currency === 'string') out.currency = s.currency;
  return out;
}

/** Tłumaczy kanał Supli na ujednolicone urządzenie (null = pomijamy). */
export function mapSuplaChannel(ch: SuplaChannel): UnifiedDevice | null {
  const fn = ch.function?.name ?? 'NONE';
  if (fn === 'NONE' || ch.hidden) return null;
  // Sceny Supli są kanałami SCENE (wiki) — uruchamiamy je, ale nie jako urządzenia.
  if (fn === 'SCENE') return null;

  const spec: FunctionSpec = FUNCTIONS[fn] ?? { type: 'other', caps: [], kind: fn.toLowerCase() };
  const s = ch.state ?? {};
  const state: Record<string, unknown> = {};
  if (spec.kind) state.kind = spec.kind;
  if (spec.unit) state.unit = spec.unit;

  // Włącz/wyłącz, jasność, kolor
  if (typeof s.on === 'boolean') state.on = s.on;
  if (num(s.brightness) !== undefined) state.brightness = s.brightness;
  const color = suplaColorToHex(s.color);
  if (color) state.color = color;
  if (num(s.color_brightness) !== undefined) state.colorBrightness = s.color_brightness;
  if (state.on === undefined && (spec.type === 'dimmer' || spec.type === 'rgb_light')) {
    state.on = ((num(s.brightness) ?? 0) > 0) || ((num(s.color_brightness) ?? 0) > 0);
  }

  // Rolety: shut = % zamknięcia → position = % otwarcia
  if (num(s.shut) !== undefined) state.position = 100 - (s.shut as number);
  if (typeof s.is_calibrating === 'boolean') state.calibrating = s.is_calibrating;

  // Bramy, garaże, zamki, czujniki: hi = zamknięte (czujnik aktywny)
  if (typeof s.hi === 'boolean') state.closed = s.hi;
  if (typeof s.partial_hi === 'boolean') state.partiallyClosed = s.partial_hi;
  if (spec.type === 'gate' || spec.type === 'garage_door' || spec.type === 'lock') {
    // param2 = sparowany czujnik otwarcia; bez niego stan bramy jest nieznany.
    state.hasSensor = (ch.param2 ?? 0) > 0 || typeof s.hi === 'boolean';
  }
  // Powiązania kanałów (konfiguracja w Supli): sterownik → czujnik otwarcia
  // (param2) i czujnik częściowego otwarcia (param3, bramy); czujnik →
  // sterownik (param1). Aplikacja łączy je w jeden kafelek.
  if (spec.type === 'gate' || spec.type === 'garage_door' || spec.type === 'lock' || spec.type === 'roller_shutter') {
    if ((ch.param2 ?? 0) > 0) state.sensorId = String(ch.param2);
  }
  if ((spec.type === 'gate' || spec.type === 'garage_door') && (ch.param3 ?? 0) > 0) {
    state.partialSensorId = String(ch.param3);
  }
  if (fn.startsWith('OPENINGSENSOR_') && (ch.param1 ?? 0) > 0) state.controlsId = String(ch.param1);
  // Rolety: czas pełnego otwarcia (param1) i zamknięcia (param3) w 0,1 s.
  if (spec.type === 'roller_shutter') {
    if ((ch.param1 ?? 0) > 0) state.openingTimeMs = ch.param1! * 100;
    if ((ch.param3 ?? 0) > 0) state.closingTimeMs = ch.param3! * 100;
  }
  if (spec.kind === 'no_liquid' && typeof s.hi === 'boolean') state.detected = s.hi;

  // Pomiary
  if (num(s.temperature) !== undefined && (s.temperature as number) > -273) state.temperature = s.temperature;
  if (num(s.humidity) !== undefined && (s.humidity as number) >= 0) state.humidity = s.humidity;
  if (num(s.depth) !== undefined) state.value = s.depth;
  if (num(s.distance) !== undefined) state.value = s.distance;
  if (num(s.value) !== undefined) state.value = s.value;

  // Liczniki energii (fazy) i impulsowe (gaz, woda, ciepło)
  if (spec.type === 'energy_meter') Object.assign(state, meterState(s));
  if (spec.type === 'counter') {
    if (num(s.counter) !== undefined) state.counter = s.counter;
    if (num(s.calculatedValue) !== undefined) state.value = s.calculatedValue;
    if (typeof s.unit === 'string') state.unit = s.unit;
    if (num(s.impulsesPerUnit) !== undefined) state.impulsesPerUnit = s.impulsesPerUnit;
    if (num(s.totalCost) !== undefined) state.cost = s.totalCost;
    if (num(s.pricePerUnit) !== undefined) state.pricePerUnit = s.pricePerUnit;
    if (typeof s.currency === 'string') state.currency = s.currency;
  }

  // Nieznane funkcje: pokazujemy surowy stan, nic nie gubimy.
  if (spec.type === 'other') {
    const { connected: _c, ...raw } = s as Record<string, unknown>;
    state.raw = raw;
  }

  const name =
    ch.caption?.trim() ||
    ch.function?.caption?.trim() ||
    ch.iodevice?.comment?.trim() ||
    ch.iodevice?.name?.trim() ||
    `Supla #${ch.id}`;

  return {
    externalId: String(ch.id),
    name,
    type: spec.type,
    capabilities: spec.caps,
    online: Boolean(ch.connected ?? (s as { connected?: boolean }).connected),
    state,
  };
}

/** Tłumaczy ujednoliconą komendę na akcję Supli (PATCH /channels/{id}). */
export function suplaActionFor(command: Command): Record<string, unknown> {
  switch (command.kind) {
    case 'turn_on':
      return { action: 'TURN_ON' };
    case 'turn_off':
      return { action: 'TURN_OFF' };
    case 'toggle':
      return { action: 'TOGGLE' };
    case 'set_brightness':
      return { action: 'SET_RGBW_PARAMETERS', brightness: clampPct(command.value) };
    case 'set_color':
      return {
        action: 'SET_RGBW_PARAMETERS',
        color: `0x${command.color.replace('#', '').toUpperCase()}`,
        color_brightness: clampPct(command.value ?? 100),
      };
    case 'set_position': {
      const open = clampPct(command.value);
      if (open >= 100) return { action: 'REVEAL' };
      if (open <= 0) return { action: 'SHUT' };
      return { action: 'REVEAL_PARTIALLY', percentage: open };
    }
    case 'stop':
      return { action: 'STOP' };
    // Supla sama sprawdza czujnik: OPEN daje impuls tylko gdy zamknięte,
    // CLOSE tylko gdy otwarte — „Otwórz” nigdy nie zamknie otwartej bramy.
    case 'open':
      return { action: 'OPEN' };
    case 'close':
      return { action: 'CLOSE' };
    // Impuls „jak dzwonek”: otwórz → stop → zamknij → stop.
    case 'open_close':
      return { action: 'OPEN_CLOSE' };
    case 'step_by_step':
      return { action: 'STEP_BY_STEP' };
    case 'up_or_stop':
      return { action: 'UP_OR_STOP' };
    case 'down_or_stop':
      return { action: 'DOWN_OR_STOP' };
  }
}

function clampPct(v: number) {
  return Math.max(0, Math.min(100, Math.round(v)));
}
