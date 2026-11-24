import { z } from 'zod';
import { commandSchema, runCommand, type CommandDeps } from './commands.ts';
import type { Logger } from './log.ts';

/**
 * Automatyzacje „jeśli → to”.
 *
 * Kiedy: harmonogram albo zmiana stanu urządzenia — wykrywa je baza i wkłada
 * do kolejki (migracja 20261202000000). Hub co kilkanaście sekund odbiera
 * kolejkę, sprawdza warunki („tylko w godzinach…”, „tylko gdy brama zamknięta”)
 * i wykonuje akcje: polecenia dla urządzeń i sceny, niezależnie od marki.
 */

const hhmm = z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/);

export const conditionSchema = z.discriminatedUnion('type', [
  z.object({ type: z.literal('time_between'), from: hhmm, to: hhmm, tz: z.string().optional() }),
  z.object({
    type: z.literal('device'),
    device_id: z.string(),
    key: z.string(),
    op: z.enum(['eq', 'gt', 'lt']),
    value: z.unknown(),
  }),
]);

export const actionSchema = z.discriminatedUnion('type', [
  z.object({ type: z.literal('device'), device_id: z.string(), command: commandSchema }),
  z.object({ type: z.literal('scene'), scene_id: z.string() }),
]);

export type Condition = z.infer<typeof conditionSchema>;
export type Action = z.infer<typeof actionSchema>;

export interface AutomationRun {
  id: string;
  home_id: string;
  name: string;
  reason: string;
  conditions: unknown;
  actions: unknown;
}

const DEFAULT_TZ = 'Europe/Warsaw';

/** Minuty od północy w danej strefie czasowej. */
export function localMinutes(now: Date, tz = DEFAULT_TZ): number {
  const parts = new Intl.DateTimeFormat('en-GB', { timeZone: tz, hour: '2-digit', minute: '2-digit', hourCycle: 'h23' })
    .formatToParts(now);
  const get = (t: string) => Number(parts.find((p) => p.type === t)?.value ?? 0);
  return get('hour') * 60 + get('minute');
}

const toMinutes = (s: string) => Number(s.slice(0, 2)) * 60 + Number(s.slice(3, 5));

/** Okno czasowe, także przez północ (np. 22:00–06:00). Koniec nie wchodzi. */
export function inTimeWindow(from: string, to: string, minutes: number): boolean {
  const a = toMinutes(from);
  const b = toMinutes(to);
  if (a === b) return true;
  return a < b ? minutes >= a && minutes < b : minutes >= a || minutes < b;
}

/** To samo porównanie co automation_state_matches w bazie. */
export function stateMatches(state: Record<string, unknown>, key: string, op: string, value: unknown): boolean {
  const v = state?.[key];
  switch (op) {
    case 'eq':
      return JSON.stringify(v) === JSON.stringify(value);
    case 'gt':
      return typeof v === 'number' && typeof value === 'number' && v > value;
    case 'lt':
      return typeof v === 'number' && typeof value === 'number' && v < value;
    default:
      return false;
  }
}

/** Zła konfiguracja jednego elementu nie psuje reszty — pomijamy go. */
function parseList<T>(schema: z.ZodType<T>, raw: unknown): T[] {
  return (Array.isArray(raw) ? raw : []).flatMap((x) => {
    const r = schema.safeParse(x);
    return r.success ? [r.data] : [];
  });
}

export async function conditionsMet(
  conditions: Condition[],
  now: Date,
  deviceState: (id: string) => Promise<{ home_id: string; state: Record<string, unknown> } | null>,
  homeId: string,
): Promise<boolean> {
  for (const c of conditions) {
    if (c.type === 'time_between') {
      if (!inTimeWindow(c.from, c.to, localMinutes(now, c.tz ?? DEFAULT_TZ))) return false;
    } else {
      const d = await deviceState(c.device_id);
      if (!d || d.home_id !== homeId || !stateMatches(d.state ?? {}, c.key, c.op, c.value)) return false;
    }
  }
  return true;
}

export interface RunResult {
  skipped: boolean;
  total: number;
  failed: number;
}

/** Wykonuje jedną automatyzację (uprawnienia: ustawiał ją administrator domu). */
export async function runAutomation(run: AutomationRun, deps: CommandDeps & { log: Logger; now?: Date }): Promise<RunResult> {
  const { store, log } = deps;
  const conditions = parseList(conditionSchema, run.conditions);
  const actions = parseList(actionSchema, run.actions);
  const ok = await conditionsMet(conditions, deps.now ?? new Date(), (id) => store.device(id), run.home_id);
  if (!ok) return { skipped: true, total: actions.length, failed: 0 };

  const results = await Promise.allSettled(
    actions.map(async (a) => {
      if (a.type === 'device') {
        const device = await store.device(a.device_id);
        if (!device || device.home_id !== run.home_id) throw new Error('device_not_found');
        await runCommand(deps, device, a.command);
        return;
      }
      const scene = await store.scene(a.scene_id);
      if (!scene || scene.home_id !== run.home_id) throw new Error('scene_not_found');
      const inner = await Promise.allSettled(
        (scene.actions ?? []).map(async (sa) => {
          const device = await store.device(sa.device_id);
          if (!device || device.home_id !== run.home_id) throw new Error('device_not_found');
          await runCommand(deps, device, commandSchema.parse(sa.command));
        }),
      );
      if (inner.some((r) => r.status === 'rejected')) throw new Error('scene_partial');
    }),
  );
  const failed = results.filter((r) => r.status === 'rejected').length;
  await store.logEvent({
    homeId: run.home_id,
    kind: 'automation_run',
    payload: { automation: run.id, name: run.name, reason: run.reason, total: actions.length, failed },
  });
  if (failed) log.warn('automation partially failed', { automation: run.id, failed, total: actions.length });
  return { skipped: false, total: actions.length, failed };
}
