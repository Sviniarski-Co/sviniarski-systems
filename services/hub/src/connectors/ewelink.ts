import { createHmac, randomBytes } from 'node:crypto';
import type { Config } from '../config.ts';
import type { Capability, Command, Connector, DeviceType, OAuthTokens, UnifiedDevice } from './types.ts';

/**
 * eWeLink (CoolKit) Open API v2 + OAuth 2.0.
 * https://github.com/CoolKit-Technologies/eWeLink-API (en/OAuth2.0.md, en/APICenterV2.md)
 *
 * - Strona zgody: c2ccdn.coolkit.cc/oauth/index.html, podpis
 *   Base64(HMAC-SHA256(APP SECRET, "{clientId}_{seq}")).
 * - Powrót: ?code (ważny 30 s) &region &state.
 * - Wywołania przed zalogowaniem: "Authorization: Sign Base64(HMAC(APP SECRET, treść JSON))",
 *   po zalogowaniu: "Bearer {at}". Token 30 dni, odświeżanie 60 dni.
 * - Darmowy APPID: 50 000 wywołań / miesiąc / region, min. 500 ms między wywołaniami.
 *   Zmiany na żywo (także z aplikacji eWeLink) przychodzą przez WebSocket
 *   (live/ewelink-live.ts, Durable Object); REST co kilka minut to tylko zabezpieczenie.
 */

export type EwelinkRegion = 'eu' | 'us' | 'as' | 'cn';

export const EWELINK_HOSTS: Record<EwelinkRegion, string> = {
  eu: 'https://eu-apia.coolkit.cc',
  us: 'https://us-apia.coolkit.cc',
  as: 'https://as-apia.coolkit.cc',
  cn: 'https://cn-apia.coolkit.cn',
};

/** Serwery przydzielające adres stałego połączenia (WebSocket). */
export const EWELINK_DISPATCH: Record<EwelinkRegion, string> = {
  eu: 'https://eu-dispa.coolkit.cc',
  us: 'https://us-dispa.coolkit.cc',
  as: 'https://as-dispa.coolkit.cc',
  cn: 'https://cn-dispa.coolkit.cn',
};

export class EwelinkError extends Error {
  constructor(
    readonly code: number,
    message: string,
  ) {
    super(message);
  }
}

export function ewelinkSign(secret: string, message: string) {
  return createHmac('sha256', secret).update(Buffer.from(message, 'utf8')).digest('base64');
}

function region(value: unknown, fallback: EwelinkRegion): EwelinkRegion {
  return typeof value === 'string' && value in EWELINK_HOSTS ? (value as EwelinkRegion) : fallback;
}

/** Liczba kanałów urządzeń wielokanałowych wg UIID (urządzenia często zgłaszają 4 „switches” niezależnie od modelu). */
const CHANNELS_BY_UIID: Record<number, number> = {
  2: 2, 7: 2, 29: 2, 82: 2, 113: 2, 126: 2, 161: 2,
  3: 3, 8: 3, 30: 3, 83: 3, 114: 3, 162: 3,
  4: 4, 9: 4, 31: 4, 84: 4, 141: 4, 163: 4,
};

/**
 * Termostaty i sterowniki z czujnikiem (TH10/16, THR316/320, termostat 127,
 * głowica TRVZB): pokazujemy je jako termostat — włącz/wyłącz + temperatura.
 */
const THERMOSTAT_UIIDS = new Set([15, 181, 127, 7017]);
/** Czujniki temperatury/wilgotności bez przekaźnika. */
const TH_UIIDS = new Set([18, 102, 1770, 1771, 7014, 7033]);
/** Zigbee SNZB-02 i podobne: wartość × 100 (np. "2150" = 21,5 °C). */
const HUNDREDTHS = new Set([1770, 1771, 7014]);
/** Głowica TRVZB: wartości × 10 (np. 215 = 21,5 °C). */
const TENTHS = new Set([7017]);

export interface EwelinkThing {
  deviceid?: string;
  name?: string;
  online?: boolean;
  params?: Record<string, unknown>;
  extra?: { uiid?: number; model?: string };
  /** Klucz API właściciela urządzenia (potrzebny przy udostępnionych). */
  apikey?: string;
}

const num = (v: unknown): number | undefined => {
  const n = typeof v === 'string' && v.trim() !== '' ? Number(v) : v;
  return typeof n === 'number' && Number.isFinite(n) ? n : undefined;
};

const round1 = (v: number) => Math.round(v * 10) / 10;

/**
 * Odczyty z czujników urządzenia. Każdy model podaje je trochę inaczej
 * (tekst lub liczba, °C × 1 / × 10 / × 100, „unavailable” bez czujnika).
 */
export function ewelinkReadings(uiid: number, p: Record<string, unknown>) {
  const scale = HUNDREDTHS.has(uiid) ? 0.01 : TENTHS.has(uiid) ? 0.1 : 1;
  let temperature = num(p.currentTemperature) ?? num(p.temperature);
  let humidity = num(p.currentHumidity) ?? num(p.humidity);
  if (temperature !== undefined) temperature = round1(temperature * scale);
  if (humidity !== undefined) humidity = Math.round(humidity * (HUNDREDTHS.has(uiid) ? 0.01 : 1));
  // TH10/16 zgłaszają 0, gdy czujnik się rozłączył; odrzucamy też wartości spoza skali.
  if (temperature !== undefined && ((temperature === 0 && THERMOSTAT_UIIDS.has(uiid)) || temperature < -60 || temperature > 150)) {
    temperature = undefined;
  }
  if (humidity !== undefined && (humidity <= 0 || humidity > 100)) humidity = undefined;
  const target = num(p.curTargetTemp) ?? num(p.targetTemp);
  const targetTemperature = target === undefined ? undefined : round1(target * (TENTHS.has(uiid) ? 0.1 : 1));
  const power = num(p.power);
  const voltage = num(p.voltage);
  const battery = num(p.battery);
  return { temperature, humidity, targetTemperature, power, voltage, battery };
}

/** Urządzenie eWeLink → jedno lub kilka urządzeń w aplikacji (kanał = osobny przełącznik). */
export function mapEwelinkThing(thing: EwelinkThing): UnifiedDevice[] {
  if (!thing.deviceid) return [];
  const p = thing.params ?? {};
  const uiid = thing.extra?.uiid ?? 0;
  const name = thing.name?.trim() || thing.deviceid;
  const online = thing.online === true;

  // Pomiary dołączane do stanu (temperatura, wilgotność, moc…).
  const r = ewelinkReadings(uiid, p);
  const measures: Record<string, unknown> = {};
  for (const [k, v] of Object.entries(r)) if (v !== undefined) measures[k] = v;
  const measureCaps: Capability[] = [
    ...(r.temperature !== undefined ? (['temperature'] as const) : []),
    ...(r.humidity !== undefined ? (['humidity'] as const) : []),
    ...(r.power !== undefined ? (['power'] as const) : []),
  ];

  const switches = Array.isArray(p.switches) ? (p.switches as Array<{ switch?: string; outlet?: number }>) : null;
  if (switches && switches.length) {
    const count = CHANNELS_BY_UIID[uiid] ?? (switches.length > 1 ? Math.min(switches.length, 4) : 1);
    if (count === 1) {
      const on = switches[0]?.switch === 'on';
      const type: DeviceType = THERMOSTAT_UIIDS.has(uiid) || r.temperature !== undefined ? 'thermostat' : 'switch';
      return [{ externalId: thing.deviceid, name, type, capabilities: ['on_off', ...measureCaps], online, state: { on, ...measures } }];
    }
    return Array.from({ length: count }, (_, i) => {
      const s = switches.find((x) => x.outlet === i) ?? switches[i];
      return {
        externalId: `${thing.deviceid}:${i}`,
        name: `${name} – ${i + 1}`,
        type: 'switch' as DeviceType,
        // Czujnik całego urządzenia (np. temperatura) pokazujemy przy każdym kanale.
        capabilities: ['on_off', ...measureCaps] as Capability[],
        online,
        state: { on: s?.switch === 'on', ...measures },
      };
    });
  }

  if (typeof p.switch === 'string') {
    const type: DeviceType = THERMOSTAT_UIIDS.has(uiid) || r.temperature !== undefined ? 'thermostat' : 'switch';
    return [{ externalId: thing.deviceid, name, type, capabilities: ['on_off', ...measureCaps], online, state: { on: p.switch === 'on', ...measures } }];
  }

  if (THERMOSTAT_UIIDS.has(uiid) && r.temperature !== undefined) {
    // Głowica bez przekaźnika (TRVZB): tylko odczyt.
    return [{ externalId: thing.deviceid, name, type: 'thermometer', capabilities: measureCaps, online, state: measures }];
  }

  if (TH_UIIDS.has(uiid) || measureCaps.length) {
    const type: DeviceType = r.temperature !== undefined ? 'thermometer' : r.humidity !== undefined ? 'humidity' : 'energy_meter';
    return [{ externalId: thing.deviceid, name, type, capabilities: measureCaps, online, state: measures }];
  }

  return [{ externalId: thing.deviceid, name, type: 'other', capabilities: [], online, state: { uiid } }];
}

/**
 * Zmiana z WebSocket („update”) zawiera tylko zmienione parametry —
 * dokładamy je do znanego stanu. Kanały (`switches`) łączymy po `outlet`.
 */
export function mergeEwelinkParams(prev: Record<string, unknown>, change: Record<string, unknown>) {
  const next: Record<string, unknown> = { ...prev, ...change };
  if (Array.isArray(change.switches) && Array.isArray(prev.switches)) {
    const merged = (prev.switches as Array<{ outlet?: number }>).map((s) => ({ ...s }));
    for (const c of change.switches as Array<{ outlet?: number }>) {
      const i = merged.findIndex((s) => s.outlet === c.outlet);
      if (i >= 0) merged[i] = { ...merged[i], ...c };
      else merged.push({ ...c });
    }
    next.switches = merged;
  }
  return next;
}

export class EwelinkConnector implements Connector {
  readonly provider = 'ewelink' as const;

  constructor(
    private readonly config: Config,
    // Owinięte w funkcję: na Workers goły `fetch` jako pole klasy → „Illegal invocation”.
    private readonly fetchImpl: typeof fetch = (input, init) => fetch(input, init),
  ) {}

  isConfigured() {
    return Boolean(this.config.EWELINK_APP_ID && this.config.EWELINK_APP_SECRET);
  }

  private get appId() {
    return this.config.EWELINK_APP_ID ?? '';
  }

  private get secret() {
    return this.config.EWELINK_APP_SECRET ?? '';
  }

  authorizeUrl(state: string, redirectUri: string) {
    const seq = String(Date.now());
    const url = new URL('https://c2ccdn.coolkit.cc/oauth/index.html');
    url.searchParams.set('clientId', this.appId);
    url.searchParams.set('seq', seq);
    url.searchParams.set('authorization', ewelinkSign(this.secret, `${this.appId}_${seq}`));
    url.searchParams.set('redirectUrl', redirectUri);
    url.searchParams.set('grantType', 'authorization_code');
    url.searchParams.set('state', state);
    url.searchParams.set('nonce', randomBytes(6).toString('base64').replace(/[^a-zA-Z0-9]/g, 'x').slice(0, 8));
    url.searchParams.set('showQRCode', 'false');
    return url.toString();
  }

  private host(tokens?: OAuthTokens, regionHint?: string) {
    return EWELINK_HOSTS[region(regionHint ?? tokens?.extra?.region, this.config.EWELINK_REGION)];
  }

  private async call<T>(
    host: string,
    method: 'GET' | 'POST',
    path: string,
    auth: { bearer: string } | 'sign',
    body?: unknown,
  ): Promise<T> {
    const raw = body === undefined ? undefined : JSON.stringify(body);
    const res = await this.fetchImpl(`${host}${path}`, {
      method,
      headers: {
        'content-type': 'application/json',
        'x-ck-appid': this.appId,
        authorization: auth === 'sign' ? `Sign ${ewelinkSign(this.secret, raw ?? '')}` : `Bearer ${auth.bearer}`,
      },
      body: raw,
    });
    const json = (await res.json().catch(() => ({}))) as { error?: number; msg?: string; data?: T };
    if (!res.ok || (json.error ?? 0) !== 0) {
      throw new EwelinkError(json.error ?? res.status, `ewelink ${path}: ${json.error ?? res.status} ${json.msg ?? ''}`.trim());
    }
    return json.data as T;
  }

  async exchangeCode(code: string, redirectUri: string, extra?: Record<string, string | undefined>): Promise<OAuthTokens> {
    const reg = region(extra?.region, this.config.EWELINK_REGION);
    const data = await this.call<{ accessToken: string; refreshToken: string; atExpiredTime?: number }>(
      EWELINK_HOSTS[reg],
      'POST',
      '/v2/user/oauth/token',
      'sign',
      { code, redirectUrl: redirectUri, grantType: 'authorization_code' },
    );
    return {
      accessToken: data.accessToken,
      refreshToken: data.refreshToken,
      expiresAt: data.atExpiredTime ?? Date.now() + 30 * 86_400_000,
      extra: { region: reg },
    };
  }

  /** Odświeża token na 3 dni przed wygaśnięciem (ważny 30 dni). */
  async refresh(tokens: OAuthTokens): Promise<OAuthTokens> {
    if (!tokens.refreshToken || !tokens.expiresAt || tokens.expiresAt - Date.now() > 3 * 86_400_000) return tokens;
    const data = await this.call<{ at: string; rt: string }>(this.host(tokens), 'POST', '/v2/user/refresh', { bearer: tokens.accessToken }, { rt: tokens.refreshToken });
    return { ...tokens, accessToken: data.at, refreshToken: data.rt, expiresAt: Date.now() + 30 * 86_400_000 };
  }

  /** Surowa lista urządzeń (z pełnymi parametrami) — do mapowania i do WebSocket. */
  async listThings(tokens: OAuthTokens): Promise<EwelinkThing[]> {
    const things: EwelinkThing[] = [];
    // Stronicowanie po 30 (większe strony potrafią kończyć się błędem 500).
    for (let begin = -9999999, page = 0; page < 10; page++) {
      const q = new URLSearchParams({ lang: 'en', num: '30', beginIndex: String(begin) });
      const data = await this.call<{ thingList?: Array<{ itemType?: number; itemData?: EwelinkThing; index?: number }>; total?: number }>(
        this.host(tokens),
        'GET',
        `/v2/device/thing?${q}`,
        { bearer: tokens.accessToken },
      );
      const list = data?.thingList ?? [];
      for (const item of list) if ((item.itemType === 1 || item.itemType === 2) && item.itemData) things.push(item.itemData);
      if (list.length < 30) break;
      const last = list[list.length - 1]?.index;
      if (typeof last !== 'number') break;
      begin = last;
    }
    return things;
  }

  async listDevices(tokens: OAuthTokens): Promise<UnifiedDevice[]> {
    return (await this.listThings(tokens)).flatMap(mapEwelinkThing);
  }

  /** Klucz API użytkownika (do logowania w WebSocket). */
  async userApikey(tokens: OAuthTokens): Promise<string> {
    const data = await this.call<{ user?: { apikey?: string } }>(this.host(tokens), 'GET', '/v2/user/profile', { bearer: tokens.accessToken });
    const apikey = data?.user?.apikey;
    if (!apikey) throw new EwelinkError(500, 'ewelink: brak apikey w profilu');
    return apikey;
  }

  /** Adres serwera stałego połączenia (WebSocket) dla regionu użytkownika. */
  async websocketUrl(tokens: OAuthTokens): Promise<string> {
    const reg = region(tokens.extra?.region, this.config.EWELINK_REGION);
    const host = EWELINK_DISPATCH[reg];
    const res = await this.fetchImpl(`${host}/dispatch/app`, { headers: { authorization: `Bearer ${tokens.accessToken}` } });
    const json = (await res.json().catch(() => ({}))) as { error?: number; domain?: string; IP?: string; port?: number };
    const domain = json.domain || json.IP;
    if (!res.ok || (json.error ?? 0) !== 0 || !domain) throw new EwelinkError(json.error ?? res.status, 'ewelink dispatch failed');
    return `wss://${domain}:${json.port ?? 443}/api/ws`;
  }

  /** Pierwsza wiadomość po otwarciu WebSocket (logowanie). */
  handshake(tokens: OAuthTokens, apikey: string, now = Date.now()) {
    return JSON.stringify({
      action: 'userOnline',
      version: 8,
      ts: Math.floor(now / 1000),
      at: tokens.accessToken,
      userAgent: 'app',
      apikey,
      appid: this.appId,
      nonce: randomBytes(6).toString('base64').replace(/[^a-zA-Z0-9]/g, 'x').slice(0, 8).padEnd(8, 'x'),
      sequence: String(now),
    });
  }

  async execute(tokens: OAuthTokens, externalId: string, command: Command): Promise<void> {
    const [id, outletText] = externalId.split(':');
    const outlet = outletText === undefined ? undefined : Number(outletText);
    let on: boolean;
    switch (command.kind) {
      case 'turn_on':
        on = true;
        break;
      case 'turn_off':
        on = false;
        break;
      case 'toggle':
        on = !(await this.isOn(tokens, id, outlet));
        break;
      default:
        throw new EwelinkError(400, `ewelink: unsupported command ${command.kind}`);
    }
    const value = on ? 'on' : 'off';
    const params = outlet === undefined ? { switch: value } : { switches: [{ switch: value, outlet }] };
    await this.call(this.host(tokens), 'POST', '/v2/device/thing/status', { bearer: tokens.accessToken }, { type: 1, id, params });
  }

  private async isOn(tokens: OAuthTokens, id: string, outlet?: number) {
    const q = new URLSearchParams({ type: '1', id, params: outlet === undefined ? 'switch' : 'switches' });
    const data = await this.call<{ params?: Record<string, unknown> }>(this.host(tokens), 'GET', `/v2/device/thing/status?${q}`, { bearer: tokens.accessToken });
    const p = data?.params ?? {};
    if (outlet === undefined) return p.switch === 'on';
    const list = Array.isArray(p.switches) ? (p.switches as Array<{ switch?: string; outlet?: number }>) : [];
    return list.find((s) => s.outlet === outlet)?.switch === 'on';
  }
}
