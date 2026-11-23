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
  { externalId: 'gate-main', name: 'Brama wjazdowa', type: 'gate', capabilities: ['open_close'], online: true, state: { closed: true } },
  { externalId: 'socket-office', name: 'Biuro – gniazdko', type: 'socket', capabilities: ['on_off'], online: true, state: { on: false } },
  { externalId: 'meter-main', name: 'Licznik energii', type: 'energy_meter', capabilities: ['power', 'energy'], online: true, state: { power: 1240 } },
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
      break;
    case 'close':
      s.closed = true;
      break;
    case 'open_close':
      if (typeof s.closed === 'boolean') s.closed = !s.closed;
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
