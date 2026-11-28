import type { Command, Connector, OAuthTokens, UnifiedDevice } from './types.ts';

/**
 * Dom demonstracyjny: przykładowe urządzenia do wypróbowania aplikacji
 * bez własnej instalacji. Stan żyje w bazie — Hub zmienia go bezpośrednio
 * (`simulate`), więc zachowuje się jak prawdziwe urządzenia: działa na
 * wszystkich zalogowanych ekranach naraz, w scenach i przez asystenta.
 */
export const demoDevices: UnifiedDevice[] = [
  { externalId: 'light-living', name: 'Salon – światło', type: 'light', capabilities: ['on_off'], online: true, state: { on: true } },
  { externalId: 'dimmer-kitchen', name: 'Kuchnia – ściemniacz', type: 'dimmer', capabilities: ['on_off', 'brightness'], online: true, state: { on: true, brightness: 60 } },
  { externalId: 'shutter-bedroom', name: 'Sypialnia – roleta', type: 'roller_shutter', capabilities: ['position'], online: true, state: { position: 40 } },
  { externalId: 'light-bedroom', name: 'Sypialnia – lampka', type: 'light', capabilities: ['on_off'], online: true, state: { on: false } },
  { externalId: 'thermo-garden', name: 'Ogród – termometr', type: 'thermometer', capabilities: ['temperature', 'humidity'], online: true, state: { temperature: 6.4, humidity: 81 } },
  { externalId: 'gate-main', name: 'Brama wjazdowa', type: 'gate', capabilities: ['open_close', 'step'], online: true, state: { kind: 'gate', closed: true, hasSensor: true, sensorId: 'gate-sensor' } },
  { externalId: 'garage', name: 'Garaż', type: 'garage_door', capabilities: ['open_close', 'step'], online: true, state: { kind: 'garage', closed: true, hasSensor: true, sensorId: 'garage-sensor' } },
  { externalId: 'garage-sensor', name: 'Garaż – czujnik', type: 'sensor', capabilities: [], online: true, state: { kind: 'garage', closed: true, controlsId: 'garage' } },
  { externalId: 'gate-sensor', name: 'Brama – czujnik', type: 'sensor', capabilities: [], online: true, state: { kind: 'gate', closed: true, controlsId: 'gate-main' } },
  { externalId: 'rgb-living', name: 'Salon – taśma LED', type: 'rgb_light', capabilities: ['on_off', 'brightness', 'color'], online: true, state: { on: true, color: '#FF8800', colorBrightness: 80, brightness: 0 } },
  { externalId: 'socket-office', name: 'Biuro – gniazdko', type: 'socket', capabilities: ['on_off'], online: true, state: { on: false } },
  {
    externalId: 'meter-main',
    name: 'Licznik energii',
    type: 'energy_meter',
    capabilities: ['power', 'energy'],
    online: true,
    state: {
      power: 1240, energy: 15234.56, energyReverse: 0, cost: 18281.47, pricePerUnit: 1.2, currency: 'PLN',
      phases: [
        { number: 1, voltage: 231.2, current: 2.31, frequency: 50.01, power: 520, powerReactive: 40, powerApparent: 534, powerFactor: 0.97, energy: 5123.4, energyReverse: 0 },
        { number: 2, voltage: 229.8, current: 1.62, frequency: 50.01, power: 360, powerReactive: 22, powerApparent: 372, powerFactor: 0.96, energy: 4980.7, energyReverse: 0 },
        { number: 3, voltage: 230.5, current: 1.6, frequency: 50.01, power: 360, powerReactive: 18, powerApparent: 369, powerFactor: 0.98, energy: 5130.46, energyReverse: 0 },
      ],
    },
  },
];

/** Nowy stan urządzenia po poleceniu. */
export function simulate(state: Record<string, unknown>, command: Command): Record<string, unknown> {
  const s = { ...state };
  switch (command.kind) {
    case 'turn_on':
      s.on = true;
      break;
    case 'turn_off':
      s.on = false;
      break;
    case 'toggle':
      s.on = !s.on;
      break;
    case 'set_brightness':
      s.brightness = command.value;
      s.on = command.value > 0;
      break;
    case 'set_position':
      s.position = command.value;
      break;
    case 'open':
      s.closed = false;
      if (typeof s.position === 'number') s.position = 100;
      break;
    case 'close':
      s.closed = true;
      if (typeof s.position === 'number') s.position = 0;
      break;
    case 'open_close':
    case 'step_by_step':
      if (typeof s.closed === 'boolean') s.closed = !s.closed;
      if (typeof s.position === 'number') s.position = s.position > 0 ? 0 : 100;
      break;
    case 'up_or_stop':
      if (typeof s.position === 'number') s.position = 100;
      break;
    case 'down_or_stop':
      if (typeof s.position === 'number') s.position = 0;
      break;
    case 'set_color':
      s.color = command.color.toUpperCase();
      s.colorBrightness = command.value ?? 100;
      s.on = true;
      break;
    case 'stop':
      break;
  }
  return s;
}

export class DemoConnector implements Connector {
  readonly provider = 'demo' as const;

  isConfigured() {
    return true;
  }

  authorizeUrl(): string {
    throw new Error('demo_has_no_oauth');
  }

  async exchangeCode(): Promise<OAuthTokens> {
    throw new Error('demo_has_no_oauth');
  }

  async refresh(tokens: OAuthTokens) {
    return tokens;
  }

  async listDevices() {
    return demoDevices;
  }

  async execute(_tokens: OAuthTokens, _externalId: string, _command: Command) {
    // Stan zmienia Hub w bazie (simulate) — tu nic nie trzeba robić.
  }
}
