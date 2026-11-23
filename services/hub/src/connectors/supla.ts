import type { Config } from '../config.ts';
import type {
  Capability,
  Command,
  Connector,
  DeviceType,
  OAuthTokens,
  UnifiedDevice,
} from './types.ts';

/**
 * Supla Cloud — REST API (v2.3.0) + OAuth2.
 *
 * Dwa sposoby połączenia:
 *  1. OAuth (docelowo): aplikacja zarejestrowana w cloud.supla.org.
 *     cloud.supla.org jest tylko brokerem — odpowiedź z tokenem zawiera
 *     `target_url`, czyli serwer (np. https://svr3.supla.org), na który
 *     wysyłamy zapytania API.
 *  2. Token osobisty (najprostszy start): Moje konto → Integracje →
 *     Tokeny dostępu. Format `losowy.base64(adres_serwera)`, nie wygasa.
 *
 * Supla nie wysyła zmian stanu (brak webhooków) — Hub odpytuje
 * GET /channels?include=state,connected co kilkanaście sekund.
 */

export const SUPLA_API_VERSION = '2.3.0';
export const SUPLA_SCOPES =
  'account_r iodevices_r channels_r channels_ea offline_access';

interface SuplaChannel {
  id: number;
  caption?: string | null;
  hidden?: boolean;
  connected?: boolean;
  function?: { name?: string; caption?: string } | null;
  iodevice?: { name?: string; comment?: string | null } | null;
  state?: Record<string, unknown> | null;
}

/** Wyciąga adres serwera Supli z tokenu osobistego. */
export function serverFromPersonalToken(token: string): string {
  const parts = token.trim().split('.');
  if (parts.length !== 2 || !parts[0] || !parts[1]) {
    throw new Error('invalid_token_format');
  }
  const url = Buffer.from(parts[1], 'base64').toString('utf8').replace(/\/+$/, '');
  if (!/^https:\/\/[a-z0-9.-]+(:\d+)?$/i.test(url)) {
    throw new Error('invalid_token_server');
  }
  return url;
}

const map: Record<string, { type: DeviceType; caps: Capability[] }> = {
  LIGHTSWITCH: { type: 'light', caps: ['on_off'] },
  STAIRCASETIMER: { type: 'light', caps: ['on_off'] },
  POWERSWITCH: { type: 'socket', caps: ['on_off'] },
  DIMMER: { type: 'dimmer', caps: ['on_off', 'brightness'] },
  RGBLIGHTING: { type: 'dimmer', caps: ['on_off', 'brightness'] },
  DIMMERANDRGBLIGHTING: { type: 'dimmer', caps: ['on_off', 'brightness'] },
  CONTROLLINGTHEROLLERSHUTTER: { type: 'roller_shutter', caps: ['position'] },
  CONTROLLINGTHEROOFWINDOW: { type: 'roller_shutter', caps: ['position'] },
  CONTROLLINGTHEGATE: { type: 'gate', caps: ['open_close'] },
  CONTROLLINGTHEGARAGEDOOR: { type: 'gate', caps: ['open_close'] },
  CONTROLLINGTHEGATEWAYLOCK: { type: 'gate', caps: ['open_close'] },
  CONTROLLINGTHEDOORLOCK: { type: 'gate', caps: ['open_close'] },
  THERMOMETER: { type: 'thermometer', caps: ['temperature'] },
  HUMIDITY: { type: 'humidity', caps: ['humidity'] },
  HUMIDITYANDTEMPERATURE: { type: 'thermometer', caps: ['temperature', 'humidity'] },
  ELECTRICITYMETER: { type: 'energy_meter', caps: ['power', 'energy'] },
  IC_ELECTRICITYMETER: { type: 'energy_meter', caps: ['energy'] },
};

const sensorFunctions = /^(OPENINGSENSOR_|NOLIQUIDSENSOR|MAILSENSOR|WINDSENSOR|PRESSURESENSOR|RAINSENSOR|WEIGHTSENSOR|DEPTHSENSOR|DISTANCESENSOR)/;

/** Tłumaczy kanał Supli na ujednolicone urządzenie (null = pomijamy). */
export function mapSuplaChannel(ch: SuplaChannel): UnifiedDevice | null {
  const fn = ch.function?.name ?? 'NONE';
  if (fn === 'NONE' || ch.hidden) return null;

  const known = map[fn] ?? (sensorFunctions.test(fn) ? { type: 'sensor' as const, caps: [] } : null);
  if (!known) return null;

  const s = ch.state ?? {};
  const state: Record<string, unknown> = {};
  if (typeof s.on === 'boolean') state.on = s.on;
  if (typeof s.brightness === 'number') {
    state.brightness = s.brightness;
    if (state.on === undefined) state.on = s.brightness > 0;
  }
  if (typeof s.color_brightness === 'number' && state.brightness === undefined) {
    state.brightness = s.color_brightness;
    if (state.on === undefined) state.on = s.color_brightness > 0;
  }
  // Supla: shut = procent zamknięcia. Ujednolicone: position = procent otwarcia.
  if (typeof s.shut === 'number') state.position = 100 - s.shut;
  if (typeof s.hi === 'boolean') state.closed = s.hi;
  if (typeof s.temperature === 'number' && s.temperature > -273) state.temperature = s.temperature;
  if (typeof s.humidity === 'number' && s.humidity >= 0) state.humidity = s.humidity;
  if (Array.isArray(s.phases)) {
    const phases = s.phases as Array<Record<string, number>>;
    state.power = phases.reduce((a, p) => a + (Number(p.powerActive) || 0), 0);
    state.energy = phases.reduce((a, p) => a + (Number(p.totalForwardActiveEnergy) || 0), 0);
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
    type: known.type,
    capabilities: known.caps,
    online: Boolean(ch.connected ?? (s as { connected?: boolean }).connected),
    state,
  };
}

/** Tłumaczy ujednoliconą komendę na akcję Supli. */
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
    case 'set_position': {
      const open = clampPct(command.value);
      if (open >= 100) return { action: 'REVEAL' };
      if (open <= 0) return { action: 'SHUT' };
      return { action: 'REVEAL_PARTIALLY', percentage: open };
    }
    case 'stop':
      return { action: 'STOP' };
    case 'open':
      return { action: 'OPEN' };
    case 'close':
      return { action: 'CLOSE' };
    case 'open_close':
      return { action: 'OPEN_CLOSE' };
  }
}

function clampPct(v: number) {
  return Math.max(0, Math.min(100, Math.round(v)));
}

export class SuplaApiError extends Error {
  constructor(
    readonly status: number,
    message: string,
  ) {
    super(message);
  }
}

export class SuplaConnector implements Connector {
  readonly provider = 'supla' as const;
  static readonly authServer = 'https://cloud.supla.org';

  constructor(
    private readonly config: Config,
    private readonly fetchImpl: typeof fetch = fetch,
  ) {}

  isConfigured() {
    return Boolean(this.config.SUPLA_CLIENT_ID && this.config.SUPLA_CLIENT_SECRET);
  }

  authorizeUrl(state: string, redirectUri: string) {
    const url = new URL('/oauth/v2/auth', SuplaConnector.authServer);
    url.searchParams.set('client_id', this.config.SUPLA_CLIENT_ID ?? '');
    url.searchParams.set('response_type', 'code');
    url.searchParams.set('redirect_uri', redirectUri);
    url.searchParams.set('scope', SUPLA_SCOPES);
    url.searchParams.set('state', state);
    return url.toString();
  }

  /** Token osobisty → OAuthTokens (bez odświeżania — nie wygasa). */
  fromPersonalToken(token: string): OAuthTokens {
    return { accessToken: token.trim(), extra: { apiUrl: serverFromPersonalToken(token) } };
  }

  async exchangeCode(code: string, redirectUri: string): Promise<OAuthTokens> {
    return this.tokenRequest({
      grant_type: 'authorization_code',
      client_id: this.config.SUPLA_CLIENT_ID,
      client_secret: this.config.SUPLA_CLIENT_SECRET,
      redirect_uri: redirectUri,
      code,
    });
  }

  async refresh(tokens: OAuthTokens): Promise<OAuthTokens> {
    if (!tokens.refreshToken) return tokens; // token osobisty
    if (tokens.expiresAt && tokens.expiresAt - Date.now() > 5 * 60_000) return tokens;
    return this.tokenRequest({
      grant_type: 'refresh_token',
      client_id: this.config.SUPLA_CLIENT_ID,
      client_secret: this.config.SUPLA_CLIENT_SECRET,
      refresh_token: tokens.refreshToken,
    });
  }

  private async tokenRequest(body: Record<string, unknown>): Promise<OAuthTokens> {
    const res = await this.fetchImpl(`${SuplaConnector.authServer}/oauth/v2/token`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(body),
    });
    if (!res.ok) throw new SuplaApiError(res.status, 'supla_token_error');
    const json = (await res.json()) as {
      access_token: string;
      refresh_token?: string;
      expires_in?: number;
      target_url: string;
    };
    return {
      accessToken: json.access_token,
      refreshToken: json.refresh_token,
      expiresAt: json.expires_in ? Date.now() + json.expires_in * 1000 : undefined,
      extra: { apiUrl: json.target_url.replace(/\/+$/, '') },
    };
  }

  private async api<T>(tokens: OAuthTokens, path: string, init?: RequestInit): Promise<T> {
    const base = String(tokens.extra?.apiUrl ?? '');
    if (!base) throw new Error('supla_missing_api_url');
    const res = await this.fetchImpl(`${base}/api/v${SUPLA_API_VERSION}${path}`, {
      ...init,
      headers: {
        authorization: `Bearer ${tokens.accessToken}`,
        accept: 'application/json',
        ...(init?.body ? { 'content-type': 'application/json' } : {}),
      },
    });
    if (!res.ok) {
      let message = `supla_http_${res.status}`;
      try {
        message = ((await res.json()) as { message?: string }).message ?? message;
      } catch {
        /* brak treści */
      }
      throw new SuplaApiError(res.status, message);
    }
    if (res.status === 202 || res.status === 204) return undefined as T;
    return (await res.json()) as T;
  }

  /** Nazwa/e-mail konta do wyświetlenia w aplikacji. */
  async accountLabel(tokens: OAuthTokens): Promise<string | undefined> {
    try {
      const me = await this.api<{ email?: string }>(tokens, '/users/current');
      return me.email;
    } catch {
      return undefined;
    }
  }

  async listDevices(tokens: OAuthTokens): Promise<UnifiedDevice[]> {
    const channels = await this.api<SuplaChannel[]>(
      tokens,
      '/channels?include=state,connected,iodevice',
    );
    return channels.map(mapSuplaChannel).filter((d): d is UnifiedDevice => d !== null);
  }

  async execute(tokens: OAuthTokens, externalId: string, command: Command): Promise<void> {
    if (!/^\d+$/.test(externalId)) throw new Error('invalid_channel_id');
    await this.api(tokens, `/channels/${externalId}`, {
      method: 'PATCH',
      body: JSON.stringify(suplaActionFor(command)),
    });
  }
}
