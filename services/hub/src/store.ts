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
  name: string;
  type: string;
  state: Record<string, unknown>;
}

export interface SceneAction {
  device_id: string;
  command: unknown;
}

export interface SceneRow {
  id: string;
  home_id: string;
  name: string;
  actions: SceneAction[];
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

  /** Integracje do synchronizacji (bez „demo”, którego nie trzeba odpytywać). */
  async activeIntegrations(): Promise<Array<IntegrationRow & { ciphertext: string }>> {
    return this.integrationsWithCredentials((q) => q.in('status', ['connected', 'error']).neq('provider', 'demo'));
  }

  async integration(id: string): Promise<(IntegrationRow & { ciphertext: string }) | null> {
    const list = await this.integrationsWithCredentials((q) => q.eq('id', id));
    return list[0] ?? null;
  }

  private async integrationsWithCredentials(
    // eslint-disable-next-line @typescript-eslint/no-explicit-any
    filter: (q: any) => any,
  ): Promise<Array<IntegrationRow & { ciphertext: string }>> {
    const res = await filter(
      this.db.from('integrations').select('id, home_id, provider, status, integration_credentials(ciphertext)'),
    );
    return ((Store.check(res) ?? []) as Record<string, unknown>[]).flatMap((r) => {
      const cred = r.integration_credentials as { ciphertext: string } | { ciphertext: string }[] | null;
      const ciphertext = Array.isArray(cred) ? cred[0]?.ciphertext : cred?.ciphertext;
      return ciphertext ? [{ ...(r as unknown as IntegrationRow), ciphertext }] : [];
    });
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
      .select('id, home_id, integration_id, provider, external_id, name, type, state')
      .eq('id', id)
      .maybeSingle();
    return Store.check(res) as DeviceRow | null;
  }

  async updateDeviceState(id: string, state: Record<string, unknown>) {
    Store.check(
      await this.db
        .from('devices')
        .update({ state, state_updated_at: new Date().toISOString() })
        .eq('id', id),
    );
  }

  async scene(id: string): Promise<SceneRow | null> {
    const res = await this.db
      .from('scenes')
      .select('id, home_id, name, actions')
      .eq('id', id)
      .maybeSingle();
    return Store.check(res) as SceneRow | null;
  }

  /** Urządzenia, których odczyty zapisujemy do historii. */
  async sampleTargets(types: string[]) {
    const res = await this.db
      .from('devices')
      .select('id, home_id, provider, type, online, state')
      .in('type', types);
    return (Store.check(res) ?? []) as Array<{
      id: string; home_id: string; provider: Provider; type: string; online: boolean; state: Record<string, unknown>;
    }>;
  }

  async insertSamples(rows: Array<{ device_id: string; home_id: string; values: Record<string, number>; ts?: string }>) {
    // Paczki po 500, żeby nie przekroczyć limitu rozmiaru żądania.
    for (let i = 0; i < rows.length; i += 500) {
      Store.check(
        await this.db.from('device_samples').upsert(rows.slice(i, i + 500), { onConflict: 'device_id,ts', ignoreDuplicates: true }),
      );
    }
  }

  /** Dane bieżącego domu dla asystenta AI (bez danych osobowych). */
  async homeSnapshot(homeId: string) {
    const [devices, rooms, scenes] = await Promise.all([
      this.db.from('devices').select('id, name, type, online, room_id, state').eq('home_id', homeId).order('name'),
      this.db.from('rooms').select('id, name').eq('home_id', homeId).order('sort_order'),
      this.db.from('scenes').select('id, name').eq('home_id', homeId).order('sort_order'),
    ]);
    return {
      devices: (Store.check(devices) ?? []) as Array<{
        id: string; name: string; type: string; online: boolean; room_id: string | null; state: Record<string, unknown>;
      }>,
      rooms: (Store.check(rooms) ?? []) as Array<{ id: string; name: string }>,
      scenes: (Store.check(scenes) ?? []) as Array<{ id: string; name: string }>,
    };
  }

  /** Historia trzymana 30 dni (aplikacja pokazuje ostatnie 7). */
  async pruneEvents(days = 30) {
    const cutoff = new Date(Date.now() - days * 86_400_000).toISOString();
    Store.check(await this.db.from('events').delete().lt('created_at', cutoff));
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
