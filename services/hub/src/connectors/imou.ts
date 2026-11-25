import { createHash, createHmac, randomUUID } from 'node:crypto';
import type { Config } from '../config.ts';
import { NotImplementedError, type Connector, type OAuthTokens, type UnifiedDevice } from './types.ts';

/**
 * Imou Open Platform (kamery i rejestratory Imou / Dahua).
 *
 * Model instalatora: kamery są na koncie deweloperskim Sviniarski
 * (AppId + AppSecret, serwer Europa Centralna = openapi-fk). Administrator
 * platformy przypisuje wybrane kanały do domu klienta; integracja domu
 * przechowuje listę tych kanałów, więc klient widzi tylko swoje kamery.
 *
 * Dokumentacja: https://open.imoulife.com/book/05-api/00.overview.html
 */

export const IMOU_HOST = 'https://openapi-fk.easy4ip.com';

/** Podpis żądania: Base64(HMAC-SHA256(klucz = hex(SHA-256(appSecret)), "time:…,nonce:…,appSecret:…")). */
export function imouSign(appSecret: string, time: number, nonce: string): string {
  const password = createHash('sha256').update(appSecret, 'utf8').digest('hex').toLowerCase();
  return createHmac('sha256', Buffer.from(password, 'utf8'))
    .update(`time:${time},nonce:${nonce},appSecret:${appSecret}`, 'utf8')
    .digest('base64');
}

export class ImouError extends Error {
  constructor(
    readonly code: string,
    message: string,
  ) {
    super(message);
  }
}

export interface ImouCamera {
  deviceId: string;
  channelId: string;
  name: string;
  model?: string;
  online: boolean;
}

interface ImouChannel {
  channelId: string;
  channelName?: string;
  channelStatus?: string;
}

interface ImouDevice {
  deviceId: string;
  deviceName?: string;
  deviceModel?: string;
  deviceStatus?: string;
  channelList?: ImouChannel[];
}

/**
 * Nazwa kanału: kamera z kilkoma obiektywami (np. Cruiser Dual: „PT Lens” i
 * „Fixed Lens”) albo rejestrator — „Przód – PT Lens”; pojedyncza — „Przód”.
 */
export function imouChannelName(d: ImouDevice, c: ImouChannel): string {
  const device = d.deviceName?.trim() || d.deviceId;
  const channel = c.channelName?.trim();
  // Nieznana liczba kanałów (np. rejestrator) — lepiej pokazać obie nazwy.
  const multi = (d.channelList?.length ?? 2) > 1;
  if (!channel || channel === device) return device;
  return multi ? `${device} – ${channel}` : device;
}

/** Kanał kamery → wspólny model urządzenia. Numer kanału zawsze jako tekst (Imou bywa niespójne). */
export function mapImouChannel(d: ImouDevice, c: ImouChannel): UnifiedDevice {
  const status = c.channelStatus ?? d.deviceStatus;
  return {
    externalId: `${d.deviceId}:${String(c.channelId)}`,
    name: imouChannelName(d, c),
    type: 'camera',
    capabilities: ['snapshot'],
    online: status === 'online',
    state: { kind: 'camera', brand: 'imou', model: d.deviceModel ?? null, deviceId: d.deviceId, channelId: String(c.channelId) },
  };
}

/**
 * Wybór adresu HLS: żądana jakość, najlepiej HTTPS (strona jest po HTTPS).
 * Imou podaje obok siebie warianty http://…m3u8 i https://…m3u8?proto=https.
 */
export function pickHls(
  streams: Array<{ hls?: string; coverUrl?: string; streamId?: number }>,
  streamId: number,
): { hls: string; cover?: string; alts: string[] } | null {
  const withHls = streams.filter((s) => typeof s.hls === 'string' && s.hls.length > 0);
  // Najpierw wybrana jakość, potem pozostałe; w każdej grupie najpierw HTTPS.
  const https = (s: { hls?: string }) => (s.hls!.startsWith('https://') ? 0 : 1);
  const ordered = [
    ...withHls.filter((s) => s.streamId === streamId).sort((a, b) => https(a) - https(b)),
    ...withHls.filter((s) => s.streamId !== streamId).sort((a, b) => https(a) - https(b)),
  ];
  // Brak wariantu HTTPS: ten sam adres po HTTPS z ?proto=https (format z dokumentacji Imou).
  const normalize = (u: string) =>
    u.startsWith('https://') ? u : `${u.replace(/^http:\/\//, 'https://')}${u.includes('?') ? '&' : '?'}proto=https`;
  const urls = [...new Set(ordered.map((s) => normalize(s.hls!)))];
  if (!urls.length) return null;
  // Zapasowe adresy (np. SD, gdy HD jest w H.265, którego przeglądarka nie odtworzy).
  return { hls: urls[0], cover: ordered[0].coverUrl, alts: urls.slice(1) };
}

/** Token aplikacji (3 dni) — współdzielony między izolatami przez Cache API Cloudflare. */
const memoryToken = new Map<string, { value: string; expiresAt: number }>();

export class ImouClient {
  constructor(
    private readonly appId: string,
    private readonly appSecret: string,
    private readonly host = IMOU_HOST,
    // Owinięte w funkcję: na Workers samo `fetch` jako pole klasy rzuca „Illegal invocation”.
    private readonly fetchImpl: typeof fetch = (input, init) => fetch(input, init),
    /** Token klienta (OAuth, „Ot_…”) — wtedy appId/appSecret to klucze projektu OAuth. */
    private readonly userToken?: string,
  ) {}

  /** Opcjonalny zapis diagnostyki odpowiedzi (do logów Huba). */
  onDiagnostics?: (info: Record<string, unknown>) => void;

  private async call<T>(method: string, params: Record<string, unknown>): Promise<T> {
    const time = Math.floor(Date.now() / 1000);
    const nonce = randomUUID();
    const res = await this.fetchImpl(`${this.host}/openapi/${method}`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        system: { ver: '1.0', appId: this.appId, sign: imouSign(this.appSecret, time, nonce), time, nonce },
        id: randomUUID(),
        params,
      }),
      signal: AbortSignal.timeout(15_000),
    });
    if (!res.ok) throw new ImouError(`HTTP${res.status}`, `imou_http_${res.status}`);
    const json = (await res.json()) as { result?: { code?: string; msg?: string; data?: T } };
    const code = json.result?.code ?? 'UNKNOWN';
    if (code !== '0') throw new ImouError(code, json.result?.msg ?? code);
    return json.result?.data as T;
  }

  private cacheKey() {
    return new Request(`https://imou-token.sviniarski.internal/${encodeURIComponent(this.appId)}`);
  }

  async accessToken(force = false): Promise<string> {
    if (this.userToken) {
      if (force) throw new ImouError('TK1002', 'user_token_expired');
      return this.userToken;
    }
    const now = Date.now();
    const mem = memoryToken.get(this.appId);
    if (!force && mem && mem.expiresAt > now) return mem.value;
    const cache = (globalThis as { caches?: { default?: Cache } }).caches?.default;
    if (!force && cache) {
      const hit = await cache.match(this.cacheKey()).catch(() => undefined);
      if (hit) {
        const cached = (await hit.json()) as { value: string; expiresAt: number };
        if (cached.expiresAt > now) {
          memoryToken.set(this.appId, cached);
          return cached.value;
        }
      }
    }
    const data = await this.call<{ accessToken: string; expireTime: number }>('accessToken', {});
    // Zapas 10 minut przed wygaśnięciem.
    const ttl = Math.max(60, Number(data.expireTime ?? 0) - 600);
    const entry = { value: data.accessToken, expiresAt: now + ttl * 1000 };
    memoryToken.set(this.appId, entry);
    if (cache) {
      await cache
        .put(this.cacheKey(), new Response(JSON.stringify(entry), { headers: { 'cache-control': `max-age=${ttl}` } }))
        .catch(() => {});
    }
    return entry.value;
  }

  /** Wywołanie z tokenem; wygasły token (TK1002) odświeżamy raz. */
  private async withToken<T>(method: string, params: Record<string, unknown>): Promise<T> {
    try {
      return await this.call<T>(method, { ...params, token: await this.accessToken() });
    } catch (e) {
      if (e instanceof ImouError && e.code === 'TK1002') {
        return this.call<T>(method, { ...params, token: await this.accessToken(true) });
      }
      throw e;
    }
  }

  /** Wszystkie kanały kamer na koncie instalatora (do przypisywania domom). */
  async listCameras(): Promise<ImouCamera[]> {
    const out: ImouCamera[] = [];
    for (let page = 1; page <= 20; page++) {
      const data = await this.withToken<{ deviceList?: ImouDevice[] }>('v2/device.detail.page', {
        page,
        pageSize: 50,
        source: 'bindAndShare',
      });
      // Diagnostyka (bez danych prywatnych): jakie pola i ile urządzeń zwraca Imou.
      if (page === 1) {
        this.onDiagnostics?.({
          keys: Object.keys((data ?? {}) as object),
          count: Array.isArray(data?.deviceList) ? data.deviceList.length : -1,
          deviceKeys: Object.keys((data?.deviceList?.[0] ?? {}) as object).slice(0, 25),
        });
      }
      const list = data?.deviceList ?? [];
      for (const d of list) {
        const channels = d.channelList?.length ? d.channelList : [{ channelId: '0', channelName: d.deviceName }];
        for (const c of channels) {
          const u = mapImouChannel(d, c);
          out.push({ deviceId: d.deviceId, channelId: String(c.channelId), name: u.name, model: d.deviceModel, online: u.online });
        }
      }
      if (list.length < 50) break;
    }
    return out;
  }

  /** Szczegóły wybranych kanałów (status online, nazwy). */
  async channels(cameras: Array<{ deviceId: string; channelId: string }>): Promise<UnifiedDevice[]> {
    const byDevice = new Map<string, Set<string>>();
    for (const c of cameras) {
      if (!byDevice.has(c.deviceId)) byDevice.set(c.deviceId, new Set());
      byDevice.get(c.deviceId)!.add(c.channelId);
    }
    const ids = [...byDevice.keys()];
    const out: UnifiedDevice[] = [];
    for (let i = 0; i < ids.length; i += 50) {
      const chunk = ids.slice(i, i + 50);
      const data = await this.withToken<{ deviceList?: ImouDevice[] }>('v2/device.detail.list', {
        deviceList: chunk.map((deviceId) => ({ deviceId, channelId: [...byDevice.get(deviceId)!] })),
      });
      for (const d of data?.deviceList ?? []) {
        const wanted = byDevice.get(d.deviceId) ?? new Set<string>();
        const channels = d.channelList?.length ? d.channelList : [{ channelId: '0', channelName: d.deviceName }];
        for (const c of channels) if (wanted.has(String(c.channelId))) out.push(mapImouChannel(d, c));
      }
    }
    return out;
  }

  /**
   * Strumień na żywo (HLS) z kanału kamery: tworzy adres (bindDeviceLive),
   * a gdy już istnieje (LV1001) — odczytuje go (getLiveStreamInfo).
   * streamId: 0 = HD, 1 = SD. Zwraca adres HTTPS (przeglądarka nie odtworzy HTTP z HTTPS).
   */
  async liveStream(deviceId: string, channelId: string, streamId: 0 | 1 = 1): Promise<{ hls: string; cover?: string; alts: string[] }> {
    type Stream = { hls?: string; coverUrl?: string; streamId?: number };
    let streams: Stream[] = [];
    try {
      const data = await this.withToken<{ streams?: Stream[] }>('bindDeviceLive', { deviceId, channelId, streamId });
      streams = data?.streams ?? [];
    } catch (e) {
      if (!(e instanceof ImouError && e.code === 'LV1001')) throw e;
    }
    // Pełna lista (z wariantem HTTPS) jest w getLiveStreamInfo.
    try {
      const info = await this.withToken<{ streams?: Stream[] }>('getLiveStreamInfo', { deviceId, channelId });
      if (info?.streams?.length) streams = info.streams;
    } catch (e) {
      if (!streams.length) throw e;
    }
    const pick = pickHls(streams, streamId);
    if (!pick) throw new ImouError('NO_HLS', 'live_without_hls');
    return pick;
  }

  /** Aktualne zdjęcie z kamery — adres pliku (ważny 7 dni). */
  async snapshotUrl(deviceId: string, channelId: string): Promise<string> {
    const data = await this.withToken<{ url?: string }>('setDeviceSnapEnhanced', { deviceId, channelId });
    if (!data?.url) throw new ImouError('NO_URL', 'snapshot_without_url');
    return data.url;
  }
}

/**
 * OAuth klienta: wymiana kodu z logowania Imou na token „Ot_…” (2 h) i jego
 * odświeżanie. Uwierzytelnienie: Basic base64(ProjectAccessKey:ProjectSecretKey).
 * https://open.imoulife.com/book/05-api/02.account/oauth/01.oauthTokenV2.html
 */
export async function imouOAuthToken(
  ak: string,
  sk: string,
  form: Record<string, string>,
  host = IMOU_HOST,
  fetchImpl: typeof fetch = (input, init) => fetch(input, init),
): Promise<OAuthTokens> {
  const res = await fetchImpl(`${host}/openapi/oauthTokenV2`, {
    method: 'POST',
    headers: {
      authorization: `Basic ${Buffer.from(`${ak}:${sk}`).toString('base64')}`,
      'content-type': 'application/x-www-form-urlencoded',
    },
    body: new URLSearchParams(form).toString(),
    signal: AbortSignal.timeout(15_000),
  });
  const json = (await res.json().catch(() => ({}))) as {
    access_token?: string;
    refresh_token?: string;
    expires_in?: number;
    error?: string;
  };
  if (!res.ok || !json.access_token) throw new ImouError(json.error ?? `HTTP${res.status}`, json.error ?? 'oauth_failed');
  return {
    accessToken: json.access_token,
    refreshToken: json.refresh_token,
    expiresAt: Date.now() + (json.expires_in ?? 7200) * 1000,
    extra: { mode: 'oauth' },
  };
}

/** Kanały przypisane do domu — zapisane (zaszyfrowane) w integracji domu. */
export function assignedCameras(tokens: OAuthTokens): Array<{ deviceId: string; channelId: string }> {
  const raw = tokens.extra?.cameras;
  return Array.isArray(raw)
    ? raw.flatMap((c) =>
        c && typeof c === 'object' && typeof (c as { deviceId?: unknown }).deviceId === 'string'
          ? [{ deviceId: String((c as { deviceId: string }).deviceId), channelId: String((c as { channelId?: unknown }).channelId ?? '0') }]
          : [],
      )
    : [];
}

export class ImouConnector implements Connector {
  readonly provider = 'imou' as const;
  private clientCache?: ImouClient;

  constructor(private readonly config: Config) {}

  isConfigured() {
    return Boolean(this.config.IMOU_APP_ID && this.config.IMOU_APP_SECRET);
  }

  get client(): ImouClient {
    if (!this.isConfigured()) throw new Error('imou_not_configured');
    return (this.clientCache ??= new ImouClient(this.config.IMOU_APP_ID!, this.config.IMOU_APP_SECRET!));
  }

  /** Logowanie klienta kontem Imou (projekt OAuth w konsoli Imou). */
  isOAuthConfigured() {
    return Boolean(this.config.IMOU_OAUTH_URL && this.config.IMOU_OAUTH_AK && this.config.IMOU_OAUTH_SK);
  }

  /** Klient API działający na tokenie klienta (konto Imou klienta). */
  userClient(tokens: OAuthTokens): ImouClient {
    return new ImouClient(this.config.IMOU_OAUTH_AK!, this.config.IMOU_OAUTH_SK!, IMOU_HOST, undefined, tokens.accessToken);
  }

  static isOAuth(tokens: OAuthTokens) {
    return tokens.extra?.mode === 'oauth';
  }

  /** Strona logowania Imou z konsoli; `state` dokładamy na wypadek, gdyby Imou go przekazało dalej. */
  authorizeUrl(state: string): string {
    if (!this.isOAuthConfigured()) throw new NotImplementedError('Imou OAuth');
    const url = new URL(this.config.IMOU_OAUTH_URL!);
    url.searchParams.set('state', state);
    return url.toString();
  }

  async exchangeCode(code: string): Promise<OAuthTokens> {
    return imouOAuthToken(this.config.IMOU_OAUTH_AK!, this.config.IMOU_OAUTH_SK!, { grant_type: 'authorization_code', code });
  }

  async refresh(tokens: OAuthTokens): Promise<OAuthTokens> {
    if (!ImouConnector.isOAuth(tokens) || !tokens.refreshToken) return tokens;
    if (tokens.expiresAt && tokens.expiresAt - Date.now() > 10 * 60_000) return tokens;
    return imouOAuthToken(this.config.IMOU_OAUTH_AK!, this.config.IMOU_OAUTH_SK!, {
      grant_type: 'refresh_token',
      refresh_token: tokens.refreshToken,
    });
  }

  async listDevices(tokens: OAuthTokens): Promise<UnifiedDevice[]> {
    if (ImouConnector.isOAuth(tokens)) {
      // Konto klienta: wszystkie jego kamery.
      const all = await this.userClient(tokens).listCameras();
      return all.length ? this.userClient(tokens).channels(all) : [];
    }
    const cameras = assignedCameras(tokens);
    return cameras.length ? this.client.channels(cameras) : [];
  }

  async execute(): Promise<void> {
    throw new NotImplementedError('Kamera nie przyjmuje poleceń');
  }
}

/** Hikvision (Hik-Partner Pro) — po rejestracji w programie partnerskim. */
export class HikvisionConnector implements Connector {
  readonly provider = 'hikvision' as const;
  isConfigured() {
    return false;
  }
  authorizeUrl(): string {
    throw new NotImplementedError('Hikvision');
  }
  async exchangeCode(): Promise<OAuthTokens> {
    throw new NotImplementedError('Hikvision');
  }
  async refresh(tokens: OAuthTokens) {
    return tokens;
  }
  async listDevices(): Promise<UnifiedDevice[]> {
    return [];
  }
  async execute(): Promise<void> {
    throw new NotImplementedError('Hikvision');
  }
}
