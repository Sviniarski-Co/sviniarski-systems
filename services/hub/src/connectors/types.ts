/**
 * Wspólny kontrakt konektorów. Każdy dostawca (Supla, eWeLink, a później
 * Shelly, Tuya, Hue…) tłumaczy swoje API na ujednolicony model urządzeń.
 */

export type Provider = 'supla' | 'ewelink' | 'demo';

export type DeviceType =
  | 'light'
  | 'switch'
  | 'socket'
  | 'dimmer'
  | 'roller_shutter'
  | 'gate'
  | 'thermometer'
  | 'humidity'
  | 'energy_meter'
  | 'sensor'
  | 'other';

export type Capability =
  | 'on_off'
  | 'brightness'
  | 'position'
  | 'open_close'
  | 'temperature'
  | 'humidity'
  | 'power'
  | 'energy';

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
  | { kind: 'open_close' };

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
  exchangeCode(code: string, redirectUri: string): Promise<OAuthTokens>;
  refresh(tokens: OAuthTokens): Promise<OAuthTokens>;
  listDevices(tokens: OAuthTokens): Promise<UnifiedDevice[]>;
  execute(tokens: OAuthTokens, externalId: string, command: Command): Promise<void>;
}

export class NotImplementedError extends Error {
  constructor(what: string) {
    super(`${what} — w przygotowaniu`);
  }
}
