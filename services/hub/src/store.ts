import type { SupabaseClient } from '@supabase/supabase-js';
import type { Provider, UnifiedDevice } from './connectors/types.ts';

export class HttpError extends Error {
  constructor(
    readonly statusCode: number,
    message: string,
  ) {
    super(message);
  }
}

export interface IntegrationRow {
  id: string;
  home_id: string;
  provider: Provider;
  status: string;
}

export interface DeviceRow {
  id: string;
  home_id: string;
  integration_id: string;
  provider: Provider;
  external_id: string;
}

/** Dostęp Huba do bazy (klucz secret — omija RLS, więc uprawnienia sprawdzamy tutaj). */
export class Store {
  constructor(private readonly db: SupabaseClient) {}

  private static check<T>(res: { data: T; error: { message: string } | null }): T {
    if (res.error) throw new Error(res.error.message);
    return res.data;
  }

  async role(userId: string, homeId: string): Promise<string | null> {
    const res = await this.db
      .from('home_members')
      .select('role')
      .eq('home_id', homeId)
      .eq('user_id', userId)
      .maybeSingle();
    return Store.check(res)?.role ?? null;
  }

  /** Dom, którym użytkownik może zarządzać (podany lub pierwszy, w którym jest adminem). */
  async adminHome(userId: string, homeId?: string): Promise<string> {
    if (homeId) {
      const role = await this.role(userId, homeId);
      if (role !== 'owner' && role !== 'admin') throw new HttpError(403, 'forbidden');
      return homeId;
    }
    const res = await this.db
      .from('home_members')
      .select('home_id, role, created_at')
      .eq('user_id', userId)
      .in('role', ['owner', 'admin'])
      .order('created_at')
      .limit(1);
    const row = Store.check(res)?.[0];
    if (!row) throw new HttpError(404, 'no_home');
    return row.home_id as string;
  }

  async saveIntegration(params: {
    homeId: string;
    provider: Provider;
    userId: string;
    accountLabel?: string;
    ciphertext: string;
  }): Promise<string> {
    const res = await this.db
      .from('integrations')
      .upsert(
        {
          home_id: params.homeId,
          provider: params.provider,
          status: 'connected',
          account_label: params.accountLabel ?? null,
          connected_by: params.userId,
          last_error: null,
        },
        { onConflict: 'home_id,provider' },
      )
      .select('id')
      .single();
    const row = Store.check(res);
    if (!row) throw new Error('integration_upsert_failed');
    const id = row.id as string;
    Store.check(
      await this.db
        .from('integration_credentials')
        .upsert({ integration_id: id, ciphertext: params.ciphertext, updated_at: new Date().toISOString() }),
    );
    return id;
  }

  async updateCredentials(integrationId: string, ciphertext: string) {
    Store.check(
      await this.db
        .from('integration_credentials')
        .update({ ciphertext, updated_at: new Date().toISOString() })
        .eq('integration_id', integrationId),
    );
  }

  async setStatus(integrationId: string, status: 'connected' | 'error', lastError?: string) {
    const patch: Record<string, unknown> = { status, last_error: lastError ?? null };
    if (status === 'connected') patch.last_sync_at = new Date().toISOString();
    Store.check(await this.db.from('integrations').update(patch).eq('id', integrationId));
  }

  async removeIntegration(homeId: string, provider: Provider) {
    Store.check(
      await this.db.from('integrations').delete().eq('home_id', homeId).eq('provider', provider),
    );
  }

  /** Integracje do synchronizacji wraz z zaszyfrowanymi tokenami. */
  async activeIntegrations(): Promise<Array<IntegrationRow & { ciphertext: string }>> {
    const res = await this.db
      .from('integrations')
      .select('id, home_id, provider, status, integration_credentials(ciphertext)')
      .in('status', ['connected', 'error']);
    return (Store.check(res) ?? []).flatMap((r: Record<string, unknown>) => {
      const cred = r.integration_credentials as { ciphertext: string } | { ciphertext: string }[] | null;
      const ciphertext = Array.isArray(cred) ? cred[0]?.ciphertext : cred?.ciphertext;
      return ciphertext ? [{ ...(r as unknown as IntegrationRow), ciphertext }] : [];
    });
  }

  async integration(id: string): Promise<(IntegrationRow & { ciphertext: string }) | null> {
    const all = await this.activeIntegrations();
    return all.find((i) => i.id === id) ?? null;
  }

  /**
   * Zapisuje urządzenia: nowe dodaje, istniejącym aktualizuje stan
   * (bez nadpisywania nazwy/pokoju nadanych przez użytkownika),
   * a te, które zniknęły u dostawcy, oznacza jako offline.
   */
  async syncDevices(integration: IntegrationRow, devices: UnifiedDevice[]) {
    const existing = Store.check(
      await this.db
        .from('devices')
        .select('id, external_id')
        .eq('integration_id', integration.id),
    ) as Array<{ id: string; external_id: string }>;
    const byExternal = new Map(existing.map((d) => [d.external_id, d.id]));
    const now = new Date().toISOString();

    const inserts = devices
      .filter((d) => !byExternal.has(d.externalId))
      .map((d) => ({
        home_id: integration.home_id,
        integration_id: integration.id,
        provider: integration.provider,
        external_id: d.externalId,
        name: d.name,
        type: d.type,
        capabilities: d.capabilities,
        online: d.online,
        state: d.state,
        state_updated_at: now,
      }));
    if (inserts.length) Store.check(await this.db.from('devices').insert(inserts));

    for (const d of devices) {
      const id = byExternal.get(d.externalId);
      if (!id) continue;
      Store.check(
        await this.db
          .from('devices')
          .update({
            type: d.type,
            capabilities: d.capabilities,
            online: d.online,
            state: d.state,
            state_updated_at: now,
          })
          .eq('id', id),
      );
    }

    const seen = new Set(devices.map((d) => d.externalId));
    const gone = existing.filter((d) => !seen.has(d.external_id)).map((d) => d.id);
    if (gone.length) {
      Store.check(await this.db.from('devices').update({ online: false }).in('id', gone));
    }
  }

  async device(id: string): Promise<DeviceRow | null> {
    const res = await this.db
      .from('devices')
      .select('id, home_id, integration_id, provider, external_id')
      .eq('id', id)
      .maybeSingle();
    return Store.check(res) as DeviceRow | null;
  }

  async logEvent(event: {
    homeId: string;
    deviceId?: string;
    kind: string;
    payload?: unknown;
    actor?: string;
  }) {
    await this.db.from('events').insert({
      home_id: event.homeId,
      device_id: event.deviceId ?? null,
      kind: event.kind,
      payload: event.payload ?? {},
      actor: event.actor ?? null,
    });
  }
}
