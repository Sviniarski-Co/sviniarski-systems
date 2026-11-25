import type { Connector, OAuthTokens, Provider } from './connectors/types.ts';
import type { Vault } from './crypto.ts';
import type { Logger } from './log.ts';
import type { IntegrationRow, Store } from './store.ts';

/**
 * Synchronizacja stanu urządzeń. Supla nie wysyła zmian, więc harmonogram
 * (Durable Object, zob. worker.ts) wywołuje `syncAll` co kilkanaście sekund.
 * Po komendzie `syncSoon` odświeża stan po ~1,5 s — w tle, po odpowiedzi.
 */
export class SyncService {
  private running = new Set<string>();

  constructor(
    private readonly store: Store,
    private readonly vault: Vault,
    private readonly connectors: Record<Provider, Connector>,
    private readonly log: Logger,
    /** Praca w tle po wysłaniu odpowiedzi (ctx.waitUntil). */
    private readonly defer: (work: Promise<unknown>) => void,
  ) {}

  /**
   * Kamery zmieniają się rzadko (nazwa, online), a każde zapytanie do Imou
   * zjada darmowy limit (30 tys./mies.) — synchronizujemy je co 10 minut.
   */
  static readonly slowProviders: Partial<Record<Provider, number>> = {
    imou: 10 * 60_000,
    hikvision: 10 * 60_000,
    // eWeLink: darmowy limit 50 000 wywołań / miesiąc → co 3 min (+ od razu po poleceniu).
    ewelink: 3 * 60_000,
  };

  async syncAll(now = Date.now()) {
    const list = (await this.store.activeIntegrations()).filter((i) => {
      const every = SyncService.slowProviders[i.provider];
      if (!every || !i.last_sync_at || i.status === 'error') return true;
      return now - Date.parse(i.last_sync_at) >= every;
    });
    await Promise.allSettled(list.map((i) => this.syncOne(i, i.ciphertext)));
    return list.length;
  }

  /** Odszyfrowuje tokeny, odświeża je w razie potrzeby i zapisuje z powrotem. */
  async tokensFor(integration: IntegrationRow, ciphertext: string): Promise<OAuthTokens> {
    const connector = this.connectors[integration.provider];
    const tokens = this.vault.decrypt<OAuthTokens>(ciphertext);
    const fresh = await connector.refresh(tokens);
    if (fresh !== tokens) {
      await this.store.updateCredentials(integration.id, this.vault.encrypt(fresh));
    }
    return fresh;
  }

  async syncOne(integration: IntegrationRow, ciphertext: string) {
    if (this.running.has(integration.id)) return;
    this.running.add(integration.id);
    try {
      const tokens = await this.tokensFor(integration, ciphertext);
      const devices = await this.connectors[integration.provider].listDevices(tokens);
      // Urządzenia i status „connected” zapisuje jedna funkcja w bazie.
      await this.store.syncDevices(integration, devices);
    } catch (e) {
      const message = e instanceof Error ? e.message : String(e);
      this.log.warn('sync failed', { integration: integration.id, message });
      await this.store.setStatus(integration.id, 'error', message).catch(() => {});
    } finally {
      this.running.delete(integration.id);
    }
  }

  syncSoon(integrationId: string, delayMs = 1500) {
    this.defer(
      (async () => {
        if (delayMs) await new Promise((r) => setTimeout(r, delayMs));
        const i = await this.store.integration(integrationId).catch(() => null);
        if (i) await this.syncOne(i, i.ciphertext);
      })(),
    );
  }
}
