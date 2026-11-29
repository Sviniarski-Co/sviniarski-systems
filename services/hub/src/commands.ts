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

/**
 * Dodatki do polecenia od aplikacji, która je wysłała: identyfikator okna
 * aplikacji (`client`) i ruch, który ta aplikacja właśnie pokazała (`motion`).
 * Trafiają do wpisu w historii, więc każda inna otwarta aplikacja — także na
 * drugim urządzeniu tego samego konta — od razu pokazuje ten sam ruch bramy
 * z tym samym procentem, a aplikacja-nadawca nie powtarza animacji.
 * Błędne dodatki są pomijane: nigdy nie blokują samego polecenia.
 */
const metaSchema = z.object({
  client: z.string().min(1).max(64).optional(),
  motion: z
    .object({
      dir: z.union([z.literal(-1), z.literal(0), z.literal(1)]),
      from: z.number().min(0).max(1),
      target: z.number().min(0).max(1).nullish(),
    })
    .optional(),
});

export interface CommandMeta {
  client?: string;
  motion?: { dir: -1 | 0 | 1; from: number; target?: number | null; at: string };
}

export function commandMeta(raw: unknown, now = new Date()): CommandMeta {
  const out: CommandMeta = {};
  if (!raw || typeof raw !== 'object') return out;
  const r = raw as Record<string, unknown>;
  const client = metaSchema.shape.client.safeParse(r.client);
  if (client.success && client.data) out.client = client.data;
  const motion = metaSchema.shape.motion.safeParse(r.motion);
  if (motion.success && motion.data) {
    const m = motion.data;
    // Czas startu ruchu według zegara Huba — wspólny dla wszystkich urządzeń.
    out.motion = { dir: m.dir, from: m.from, ...(m.target != null ? { target: m.target } : {}), at: now.toISOString() };
  }
  return out;
}
