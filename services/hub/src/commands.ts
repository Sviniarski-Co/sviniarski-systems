import { z } from 'zod';
import type { Connector, Command, Provider } from './connectors/types.ts';
import { simulate } from './connectors/demo.ts';
import { HttpError, type DeviceRow, type Store } from './store.ts';
import type { SyncService } from './sync.ts';

export const commandSchema = z.discriminatedUnion('kind', [
  z.object({ kind: z.literal('turn_on') }),
  z.object({ kind: z.literal('turn_off') }),
  z.object({ kind: z.literal('toggle') }),
  z.object({ kind: z.literal('set_brightness'), value: z.number().min(0).max(100) }),
  z.object({ kind: z.literal('set_position'), value: z.number().min(0).max(100) }),
  z.object({ kind: z.literal('stop') }),
  z.object({ kind: z.literal('open') }),
  z.object({ kind: z.literal('close') }),
  z.object({ kind: z.literal('open_close') }),
  z.object({ kind: z.literal('step_by_step') }),
  z.object({ kind: z.literal('up_or_stop') }),
  z.object({ kind: z.literal('down_or_stop') }),
  z.object({
    kind: z.literal('set_color'),
    color: z.string().regex(/^#[0-9a-fA-F]{6}$/),
    value: z.number().min(0).max(100).optional(),
  }),
]);

/** Role, które mogą sterować urządzeniami (gość tylko ogląda). */
export const canControl = (role: string | null) => role !== null && role !== 'guest';

export interface CommandDeps {
  store: Store;
  sync: SyncService;
  connectors: Record<Provider, Connector>;
}

/**
 * Wykonuje polecenie na urządzeniu. Uprawnienia sprawdza wywołujący.
 * Dom demonstracyjny zmienia stan bezpośrednio w bazie; prawdziwi dostawcy
 * dostają polecenie przez API, a stan wraca przy najbliższej synchronizacji.
 */
export async function runCommand(deps: CommandDeps, device: DeviceRow, command: Command) {
  const { store, sync, connectors } = deps;

  if (device.provider === 'demo') {
    await store.updateDeviceState(device.id, simulate(device.state ?? {}, command));
    return;
  }

  const integration = await store.integration(device.integration_id);
  if (!integration || integration.status === 'not_connected') {
    throw new HttpError(409, 'integration_not_connected');
  }
  const tokens = await sync.tokensFor(integration, integration.ciphertext);
  try {
    await connectors[device.provider].execute(tokens, device.external_id, command);
  } catch {
    throw new HttpError(502, 'provider_command_failed');
  }
  sync.syncSoon(integration.id);
}
