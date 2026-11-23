import type { Config } from '../config.ts';
import { NotImplementedError, type Connector, type OAuthTokens } from './types.ts';

/**
 * Supla Cloud — REST API + OAuth2.
 * Aplikację OAuth rejestruje się w cloud.supla.org (Integracje → Moje aplikacje OAuth).
 * Po autoryzacji token wskazuje docelowy serwer Supli (target_url w odpowiedzi),
 * dlatego zapisujemy go w `tokens.extra.apiUrl`.
 *
 * Do zrobienia w fazie 2: wymiana kodu, odświeżanie, mapowanie kanałów
 * (RELAY, ROLLERSHUTTER, THERMOMETER, ELECTRICITYMETER…) na UnifiedDevice,
 * wykonywanie akcji (PATCH /channels/{id}).
 */
export class SuplaConnector implements Connector {
  readonly provider = 'supla' as const;
  static readonly authServer = 'https://cloud.supla.org';

  constructor(private readonly config: Config) {}

  isConfigured() {
    return Boolean(this.config.SUPLA_CLIENT_ID && this.config.SUPLA_CLIENT_SECRET);
  }

  authorizeUrl(state: string, redirectUri: string) {
    const url = new URL('/oauth/v2/auth', SuplaConnector.authServer);
    url.searchParams.set('client_id', this.config.SUPLA_CLIENT_ID ?? '');
    url.searchParams.set('response_type', 'code');
    url.searchParams.set('redirect_uri', redirectUri);
    url.searchParams.set('scope', 'account_r channels_ea channels_r iodevices_r offline_access');
    url.searchParams.set('state', state);
    return url.toString();
  }

  async exchangeCode(_code: string, _redirectUri: string): Promise<OAuthTokens> {
    throw new NotImplementedError('Supla: wymiana kodu OAuth');
  }

  async refresh(_tokens: OAuthTokens): Promise<OAuthTokens> {
    throw new NotImplementedError('Supla: odświeżanie tokenu');
  }

  async listDevices() {
    throw new NotImplementedError('Supla: lista urządzeń');
    return [];
  }

  async execute() {
    throw new NotImplementedError('Supla: sterowanie');
  }
}
