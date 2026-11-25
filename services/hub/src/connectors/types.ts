/**
 * Wspólny kontrakt konektorów. Każdy dostawca (Supla, eWeLink, a później
 * Shelly, Tuya, Hue…) tłumaczy swoje API na ujednolicony model urządzeń.
 */

export type Provider = 'supla' | 'ewelink' | 'imou' | 'hikvision' | 'demo';

export type DeviceType =
  | 'light'
  | 'switch'
  | 'socket'
  | 'dimmer'
  | 'rgb_light'
  | 'roller_shutter'
  | 'gate'
  | 'garage_door'
  | 'lock'
  | 'valve'
  | 'thermostat'
  | 'thermometer'
  | 'humidity'
  | 'energy_meter'
  | 'counter'
  | 'sensor'
  | 'camera'
  | 'other';

export type Capability =
  | 'on_off'
  | 'brightness'
  | 'position'
  | 'open_close'
  | 'temperature'
  | 'humidity'
  | 'power'
  | 'energy'
  | 'color'
  | 'step'
  | 'counter'
  | 'value'
  | 'snapshot';

export interface UnifiedDevice {
  externalId: string;
  name: string;
  type: DeviceType;
  capabilities: Capability[];
  online: boolean;
  state: Record<string, unknown>;
}

export type Command =
  | { kind: 'turn_on' }
  | { kind: 'turn_off' }
  | { kind: 'toggle' }
  | { kind: 'set_brightness'; value: number }
  | { kind: 'set_position'; value: number }
  | { kind: 'stop' }
  | { kind: 'open' }
  | { kind: 'close' }
  | { kind: 'open_close' }
  /** Rolety: jeden przycisk – jedź / stop / jedź w drugą stronę / stop. */
  | { kind: 'step_by_step' }
  | { kind: 'up_or_stop' }
  | { kind: 'down_or_stop' }
  /** Kolor RGB "#RRGGBB" + jasność koloru 0–100. */
  | { kind: 'set_color'; color: string; value?: number };

export interface OAuthTokens {
  accessToken: string;
  refreshToken?: string;
  expiresAt?: number;
  /** Dodatkowe dane dostawcy, np. adres serwera Supli lub region eWeLink. */
  extra?: Record<string, unknown>;
}

export interface Connector {
  readonly provider: Provider;
  /** Czy Hub ma skonfigurowane dane aplikacji (client id / app id). */
  isConfigured(): boolean;
  /** Adres, na który przekierowujemy użytkownika, aby wyraził zgodę. */
  authorizeUrl(state: string, redirectUri: string): string;
  /** [extra]: dodatkowe parametry powrotu, np. `region` w eWeLink. */
  exchangeCode(code: string, redirectUri: string, extra?: Record<string, string | undefined>): Promise<OAuthTokens>;
  refresh(tokens: OAuthTokens): Promise<OAuthTokens>;
  listDevices(tokens: OAuthTokens): Promise<UnifiedDevice[]>;
  execute(tokens: OAuthTokens, externalId: string, command: Command): Promise<void>;
}

export class NotImplementedError extends Error {
  constructor(what: string) {
    super(`${what} — w przygotowaniu`);
  }
}
