import type { FastifyBaseLogger } from 'fastify';
import type { Connector, OAuthTokens, Provider } from './connectors/types.ts';
import type { Vault } from './crypto.ts';
import type { IntegrationRow, Store } from './store.ts';

/**
 * Cykliczna synchronizacja stanu urządzeń. Supla nie wysyła zmian,
 * więc odpytujemy co `intervalMs`. Po komendzie wywołujemy `syncSoon`,
 * aby nowy stan pojawił się w aplikacji po ~1,5 s.
 */
export class SyncService {
  private timer?: NodeJS.Timeout;
  private running = new Set<string>();

  constructor(
    private readonly store: Store,
    private readonly vault: Vault,
    private readonly connectors: Record<Provider, Connector>,
    private readonly log: FastifyBaseLogger,
    private readonly intervalMs = 15_000,
  ) {}

  start() {
    const tick = async () => {
      try {
        const list = await this.store.activeIntegrations();
        await Promise.allSettled(list.map((i) => this.syncOne(i, i.ciphertext)));
      } catch (e) {
        this.log.error({ err: e }, 'sync tick failed');
      }
    };
    void tick();
    this.timer = setInterval(tick, this.intervalMs);
  }

  stop() {
    clearInterval(this.timer);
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
      await this.store.syncDevices(integration, devices);
      await this.store.setStatus(integration.id, 'connected');
    } catch (e) {
      const message = e instanceof Error ? e.message : String(e);
      this.log.warn({ integration: integration.id, message }, 'sync failed');
      await this.store.setStatus(integration.id, 'error', message).catch(() => {});
    } finally {
      this.running.delete(integration.id);
    }
  }

  syncSoon(integrationId: string, delayMs = 1500) {
    setTimeout(async () => {
      const i = await this.store.integration(integrationId).catch(() => null);
      if (i) await this.syncOne(i, i.ciphertext);
    }, delayMs);
  }
}
