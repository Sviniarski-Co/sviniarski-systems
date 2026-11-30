import { mapEwelinkThing, mergeEwelinkParams, type EwelinkConnector, type EwelinkThing } from '../connectors/ewelink.ts';
import type { OAuthTokens, UnifiedDevice } from '../connectors/types.ts';
import type { Logger } from '../log.ts';

/**
 * Stałe połączenie z eWeLink (WebSocket) dla jednej integracji.
 *
 * eWeLink sam wysyła każdą zmianę stanu — także tę zrobioną w aplikacji
 * eWeLink, przyciskiem na ścianie czy przez Alexę — więc w naszej aplikacji
 * widać ją po ułamku sekundy, bez odpytywania (które zjadałoby darmowy limit
 * 50 000 wywołań / miesiąc). Protokół: en/APICenterV2.md, „Real Time Control Device”.
 *
 *  1. REST: lista urządzeń z pełnymi parametrami (zapamiętujemy je),
 *  2. REST: apikey użytkownika i adres serwera (dispatch),
 *  3. WebSocket: „userOnline”, potem „ping” co hbInterval,
 *  4. „update” / „sysmsg” → dokładamy zmienione parametry do zapamiętanych
 *     i zapisujemy stan urządzenia w bazie (Realtime pokazuje go w aplikacji).
 */

export interface LiveSocket {
  send(data: string): void;
  close(code?: number, reason?: string): void;
  addEventListener(type: 'message', fn: (e: { data: unknown }) => void): void;
  addEventListener(type: 'close' | 'error', fn: (e: unknown) => void): void;
}

export interface EwelinkLiveDeps {
  connector: EwelinkConnector;
  /** Aktualne (w razie potrzeby odświeżone) tokeny integracji. */
  tokens(): Promise<OAuthTokens>;
  openSocket(url: string): Promise<LiveSocket>;
  /** Pełna synchronizacja (nowe urządzenia, nazwy, typy). */
  syncDevices(devices: UnifiedDevice[]): Promise<void>;
  /** Zmiana stanu już znanych urządzeń. */
  patchDevices(devices: UnifiedDevice[]): Promise<void>;
  log: Logger;
  setInterval?: (fn: () => void, ms: number) => unknown;
  clearInterval?: (handle: unknown) => void;
}

export class EwelinkLiveSession {
  /** Ostatnie znane parametry urządzeń, po deviceid. */
  readonly things = new Map<string, EwelinkThing>();
  private socket: LiveSocket | null = null;
  private heartbeat: unknown = null;
  private closed = false;
  /** Kolejka zapisów — zmiany jednego urządzenia trafiają do bazy po kolei. */
  private writes: Promise<unknown> = Promise.resolve();
  online = false;
  openedAt = 0;

  constructor(
    readonly integrationId: string,
    private readonly deps: EwelinkLiveDeps,
    private readonly onClose: (session: EwelinkLiveSession) => void = () => {},
  ) {}

  get isClosed() {
    return this.closed;
  }

  async start() {
    const { connector, log } = this.deps;
    try {
      const tokens = await this.deps.tokens();
      const things = await connector.listThings(tokens);
      for (const t of things) if (t.deviceid) this.things.set(t.deviceid, t);
      await this.deps.syncDevices(things.flatMap(mapEwelinkThing));

      const apikey = await connector.userApikey(tokens);
      const url = await connector.websocketUrl(tokens);
      if (this.closed) return;
      const ws = await this.deps.openSocket(url);
      if (this.closed) {
        ws.close(1000, 'stopped');
        return;
      }
      this.socket = ws;
      this.openedAt = Date.now();
      ws.addEventListener('message', (e) => this.onMessage(e.data));
      ws.addEventListener('close', () => this.finish('socket closed'));
      ws.addEventListener('error', () => this.finish('socket error'));
      ws.send(connector.handshake(tokens, apikey));
    } catch (e) {
      log.warn('ewelink live: start failed', { integration: this.integrationId, message: e instanceof Error ? e.message : String(e) });
      this.finish('start failed');
    }
  }

  stop() {
    if (this.closed) return;
    try {
      this.socket?.close(1000, 'stopped');
    } catch {
      /* już zamknięte */
    }
    this.finish('stopped');
  }

  private finish(reason: string) {
    if (this.closed) return;
    this.closed = true;
    this.online = false;
    if (this.heartbeat !== null) (this.deps.clearInterval ?? clearInterval)(this.heartbeat as never);
    this.heartbeat = null;
    if (reason !== 'stopped') this.deps.log.info('ewelink live: closed', { integration: this.integrationId, reason });
    this.onClose(this);
  }

  /** Obsługa jednej wiadomości z serwera (publiczna dla testów). */
  onMessage(raw: unknown) {
    const text = typeof raw === 'string' ? raw : raw instanceof ArrayBuffer ? new TextDecoder().decode(raw) : String(raw);
    if (text === 'pong') return;
    let msg: {
      action?: string;
      error?: number;
      deviceid?: string;
      params?: Record<string, unknown>;
      config?: { hb?: number; hbInterval?: number };
    };
    try {
      msg = JSON.parse(text);
    } catch {
      return;
    }

    // Odpowiedź na „userOnline”.
    if (!msg.action && !msg.deviceid && msg.error !== undefined) {
      if (msg.error !== 0) {
        this.deps.log.warn('ewelink live: handshake rejected', { integration: this.integrationId, error: msg.error });
        try {
          this.socket?.close(1000, 'rejected');
        } catch {
          /* już zamknięte */
        }
        this.finish('handshake rejected');
        return;
      }
      this.online = true;
      const every = Math.max(30, Math.floor((msg.config?.hbInterval ?? 90) * 0.75)) * 1000;
      this.heartbeat = (this.deps.setInterval ?? setInterval)(() => {
        try {
          this.socket?.send('ping');
        } catch {
          this.finish('ping failed');
        }
      }, every);
      this.deps.log.info('ewelink live: connected', { integration: this.integrationId, devices: this.things.size });
      return;
    }

    if (!msg.deviceid || !msg.params || typeof msg.params !== 'object') return;
    const thing = this.things.get(msg.deviceid);
    if (!thing) return; // nowe urządzenie — doda je zwykła synchronizacja

    let next: EwelinkThing;
    if (msg.action === 'update') {
      next = { ...thing, params: mergeEwelinkParams(thing.params ?? {}, msg.params) };
    } else if (msg.action === 'sysmsg' && typeof msg.params.online === 'boolean') {
      next = { ...thing, online: msg.params.online };
    } else {
      return;
    }
    this.things.set(msg.deviceid, next);
    const devices = mapEwelinkThing(next);
    this.writes = this.writes
      .then(() => this.deps.patchDevices(devices))
      .catch((e) => this.deps.log.warn('ewelink live: write failed', { integration: this.integrationId, message: e instanceof Error ? e.message : String(e) }));
  }

  /** Do testów: poczekaj na zapisy. */
  flush() {
    return this.writes;
  }
}

/**
 * Wszystkie połączenia eWeLink jednego Huba. `reconcile` (co minutę i po
 * nowym połączeniu konta) otwiera brakujące, zamyka zbędne i ponawia
 * zerwane z rosnącą przerwą — eWeLink blokuje IP za zbyt częste logowanie.
 */
export class EwelinkLiveManager {
  readonly sessions = new Map<string, EwelinkLiveSession>();
  private retry = new Map<string, { at: number; delay: number }>();

  constructor(
    private readonly make: (integrationId: string, onClose: (s: EwelinkLiveSession) => void) => EwelinkLiveSession,
    private readonly now: () => number = Date.now,
  ) {}

  static readonly minDelay = 15_000;
  static readonly maxDelay = 10 * 60_000;

  reconcile(integrationIds: string[]) {
    const wanted = new Set(integrationIds);
    for (const [id, s] of this.sessions) {
      if (!wanted.has(id)) {
        this.sessions.delete(id);
        this.retry.delete(id);
        s.stop();
      }
    }
    const started: EwelinkLiveSession[] = [];
    for (const id of wanted) {
      const s = this.sessions.get(id);
      if (s && !s.isClosed) continue;
      const r = this.retry.get(id);
      if (r && r.at > this.now()) continue;
      const session = this.make(id, (closed) => this.closed(closed));
      this.sessions.set(id, session);
      started.push(session);
    }
    return started;
  }

  private closed(s: EwelinkLiveSession) {
    if (this.sessions.get(s.integrationId) !== s) return;
    // Połączenie, które działało ≥ 5 min, ponawiamy szybko; inaczej przerwa rośnie.
    const prev = this.retry.get(s.integrationId)?.delay ?? 0;
    const stable = s.openedAt > 0 && this.now() - s.openedAt >= 5 * 60_000;
    const delay = stable || !prev ? EwelinkLiveManager.minDelay : Math.min(prev * 2, EwelinkLiveManager.maxDelay);
    this.retry.set(s.integrationId, { at: this.now() + delay, delay });
  }

  /** Za ile ms warto ponowić najbliższe zerwane połączenie (null = nic nie czeka). */
  nextRetryIn() {
    let best: number | null = null;
    for (const [id, r] of this.retry) {
      const s = this.sessions.get(id);
      if (s && !s.isClosed) continue;
      const wait = Math.max(0, r.at - this.now());
      best = best === null ? wait : Math.min(best, wait);
    }
    return best;
  }
}
