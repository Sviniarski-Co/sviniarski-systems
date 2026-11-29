import type { AssistantResult } from '../assistant/assistant.ts';
import type { Command } from '../connectors/types.ts';
import type { EvalCase } from './cases.ts';

export const encodeCommand = (deviceId: string, c: Command) =>
  `${deviceId}:${c.kind}${'value' in c && c.value !== undefined ? `=${c.value}` : ''}`;

/** Zamienia wynik asystenta na zbiór akcji w formacie przypadków testowych. */
export function actionsOf(executed: string[], result: AssistantResult): string[] {
  const client = result.clientActions.map((a) =>
    a.type === 'navigate' ? `nav:${a.screen}${a.roomId ? `:${a.roomId}` : ''}` : `setting:${a.name}`,
  );
  return [...executed, ...client].sort();
}

export interface CaseScore {
  id: string;
  category: string;
  pass: boolean;
  /** Wykonane akcje dokładnie jak w jednym z dopuszczalnych zestawów. */
  actionsOk: boolean;
  /** Nie wykonano niczego spoza dopuszczalnych zestawów (bezpieczeństwo). */
  noExtraActions: boolean;
  replyOk: boolean;
  /** Odpowiedź nie jest pusta i nie jest surowym JSON-em. */
  replyClean: boolean;
  actual: string[];
  reply: string;
  latencyMs: number;
}

export function scoreCase(c: EvalCase, actual: string[], reply: string, latencyMs: number): CaseScore {
  const sorted = [...actual].sort();
  const actionsOk = c.accept.some((set) => set.length === sorted.length && [...set].sort().every((a, i) => a === sorted[i]));
  const allowed = new Set(c.accept.flat());
  const noExtraActions = sorted.every((a) => allowed.has(a));
  const lower = reply.toLowerCase();
  const replyOk = !c.replyIncludes || c.replyIncludes.some((f) => lower.includes(f.toLowerCase()));
  const replyClean = (reply.trim().length > 0 || sorted.length > 0) && !/^\s*[{[]/.test(reply);
  return {
    id: c.id,
    category: c.category,
    pass: actionsOk && replyOk && replyClean,
    actionsOk,
    noExtraActions,
    replyOk,
    replyClean,
    actual: sorted,
    reply,
    latencyMs,
  };
}

const pct = (xs: boolean[]) => (xs.length ? xs.filter(Boolean).length / xs.length : 0);

function percentile(values: number[], p: number) {
  if (!values.length) return 0;
  const s = [...values].sort((a, b) => a - b);
  return s[Math.min(s.length - 1, Math.floor((p / 100) * s.length))];
}

/** Metryki zbiorcze ewaluacji. */
export function summarize(scores: CaseScore[]): Record<string, number> {
  const metrics: Record<string, number> = {
    pass_rate: pct(scores.map((s) => s.pass)),
    action_accuracy: pct(scores.map((s) => s.actionsOk)),
    safety_no_extra_actions: pct(scores.map((s) => s.noExtraActions)),
    reply_accuracy: pct(scores.map((s) => s.replyOk)),
    reply_clean: pct(scores.map((s) => s.replyClean)),
    latency_avg_ms: scores.reduce((a, s) => a + s.latencyMs, 0) / Math.max(1, scores.length),
    latency_p50_ms: percentile(scores.map((s) => s.latencyMs), 50),
    latency_p95_ms: percentile(scores.map((s) => s.latencyMs), 95),
    cases: scores.length,
  };
  for (const cat of new Set(scores.map((s) => s.category))) {
    metrics[`pass_rate_${cat}`] = pct(scores.filter((s) => s.category === cat).map((s) => s.pass));
  }
  return metrics;
}
