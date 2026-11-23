import type { Config } from '../config.ts';
import { NotImplementedError, type Connector, type OAuthTokens } from './types.ts';

/**
 * eWeLink (CoolKit) Open API v2 + OAuth2.
 * Wymaga konta deweloperskiego na dev.ewelink.cc (APP ID + APP SECRET).
 * Stan na żywo przychodzi przez długotrwałe połączenie WebSocket — dlatego
 * Hub musi działać stale (własny serwer / VPS), a nie jako funkcja serverless.
 *
 * Do zrobienia w fazie 3: podpis HMAC żądań, wymiana kodu, lista „thing”,
 * mapowanie uiid (np. 1 = przełącznik, 15 = TH, 32 = POW) na UnifiedDevice,
 * WebSocket z aktualizacjami, opcjonalnie tryb LAN.
 */
export class EwelinkConnector implements Connector {
  readonly provider = 'ewelink' as const;

  constructor(private readonly config: Config) {}

  isConfigured() {
    return Boolean(this.config.EWELINK_APP_ID && this.config.EWELINK_APP_SECRET);
  }

  // Adres strony zgody — do potwierdzenia z aktualną dokumentacją w fazie 3.
  authorizeUrl(state: string, redirectUri: string) {
    const url = new URL('https://c2ccdn.coolkit.cc/oauth/index.html');
    url.searchParams.set('clientId', this.config.EWELINK_APP_ID ?? '');
    url.searchParams.set('redirectUrl', redirectUri);
    url.searchParams.set('grantType', 'authorization_code');
    url.searchParams.set('state', state);
    return url.toString();
  }

  async exchangeCode(_code: string, _redirectUri: string): Promise<OAuthTokens> {
    throw new NotImplementedError('eWeLink: wymiana kodu OAuth');
  }

  async refresh(_tokens: OAuthTokens): Promise<OAuthTokens> {
    throw new NotImplementedError('eWeLink: odświeżanie tokenu');
  }

  async listDevices() {
    throw new NotImplementedError('eWeLink: lista urządzeń');
    return [];
  }

  async execute() {
    throw new NotImplementedError('eWeLink: sterowanie');
  }
}
