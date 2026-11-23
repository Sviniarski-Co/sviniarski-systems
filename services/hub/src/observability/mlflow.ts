import * as mlflow from 'mlflow-tracing';
import type { ChatFn, ChatMessage } from '../assistant/llm.ts';

/**
 * Integracja z MLflow:
 *  - śledzenie (tracing) wywołań asystenta i modelu — włączane zmienną
 *    MLFLOW_TRACKING_URI; domyślnie BEZ treści rozmów (same liczby),
 *    treść tylko po świadomym ustawieniu MLFLOW_TRACE_CONTENT=true,
 *  - klient REST do zapisywania przebiegów ewaluacji (parametry, metryki, artefakty).
 */

export interface TracingOptions {
  trackingUri?: string;
  experiment: string;
  traceContent: boolean;
}

export class MlflowRest {
  constructor(private readonly base: string) {}

  private async call<T>(method: string, path: string, body?: unknown): Promise<T> {
    const res = await fetch(`${this.base.replace(/\/+$/, '')}${path}`, {
      method,
      headers: body === undefined ? {} : { 'content-type': 'application/json' },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    const text = await res.text();
    if (!res.ok) throw new Error(`mlflow ${method} ${path} -> ${res.status} ${text.slice(0, 200)}`);
    return (text ? JSON.parse(text) : {}) as T;
  }

  /** Id eksperymentu o danej nazwie (tworzy go, jeśli nie istnieje). */
  async experimentId(name: string): Promise<string> {
    try {
      const r = await this.call<{ experiment: { experiment_id: string } }>(
        'GET',
        `/api/2.0/mlflow/experiments/get-by-name?experiment_name=${encodeURIComponent(name)}`,
      );
      return r.experiment.experiment_id;
    } catch {
      const r = await this.call<{ experiment_id: string }>('POST', '/api/2.0/mlflow/experiments/create', { name });
      return r.experiment_id;
    }
  }

  async createRun(experimentId: string, runName: string, tags: Record<string, string> = {}) {
    const r = await this.call<{ run: { info: { run_id: string; artifact_uri: string } } }>(
      'POST',
      '/api/2.0/mlflow/runs/create',
      {
        experiment_id: experimentId,
        run_name: runName,
        start_time: Date.now(),
        tags: Object.entries(tags).map(([key, value]) => ({ key, value })),
      },
    );
    return { runId: r.run.info.run_id, artifactUri: r.run.info.artifact_uri };
  }

  async logBatch(runId: string, params: Record<string, string | number>, metrics: Record<string, number>) {
    const ts = Date.now();
    await this.call('POST', '/api/2.0/mlflow/runs/log-batch', {
      run_id: runId,
      params: Object.entries(params).map(([key, value]) => ({ key, value: String(value).slice(0, 6000) })),
      metrics: Object.entries(metrics).map(([key, value]) => ({ key, value, timestamp: ts, step: 0 })),
    });
  }

  /** Wgrywa plik do artefaktów przebiegu (serwer z --serve-artifacts, domyślne w MLflow 3). */
  async logArtifact(artifactUri: string, fileName: string, content: string, contentType = 'application/json') {
    const path = artifactUri.replace(/^mlflow-artifacts:\/*/, '');
    const res = await fetch(
      `${this.base.replace(/\/+$/, '')}/api/2.0/mlflow-artifacts/artifacts/${path}/${encodeURIComponent(fileName)}`,
      { method: 'PUT', headers: { 'content-type': contentType }, body: content },
    );
    if (!res.ok) throw new Error(`mlflow artifact upload -> ${res.status}`);
  }

  async finishRun(runId: string, status: 'FINISHED' | 'FAILED' = 'FINISHED') {
    await this.call('POST', '/api/2.0/mlflow/runs/update', { run_id: runId, status, end_time: Date.now() });
  }
}

let enabled = false;
let traceContent = false;

/** Włącza śledzenie, jeśli ustawiono MLFLOW_TRACKING_URI. Zwraca, czy jest aktywne. */
export async function initTracing(opts: TracingOptions): Promise<boolean> {
  if (!opts.trackingUri) return false;
  const experimentId = await new MlflowRest(opts.trackingUri).experimentId(opts.experiment);
  mlflow.init({ trackingUri: opts.trackingUri, experimentId });
  enabled = true;
  traceContent = opts.traceContent;
  return true;
}

export const tracingEnabled = () => enabled;

/** Bez treści: tylko rozmiary wiadomości (prywatność domyślnie). */
function describeMessages(messages: ChatMessage[]) {
  return traceContent
    ? { messages }
    : { messages: messages.map((m) => ({ role: m.role, chars: m.content.length })) };
}

/** Owija klienta modelu w span typu LLM. */
export function tracedChat(chat: ChatFn, model: string): ChatFn {
  return async (messages) => {
    if (!enabled) return chat(messages);
    return mlflow.withSpan(
      async (span) => {
        const out = await chat(messages);
        span.setOutputs(traceContent ? { response: out } : { chars: out.length });
        return out;
      },
      {
        name: 'llm.chat',
        spanType: mlflow.SpanType.LLM,
        inputs: describeMessages(messages),
        attributes: { model },
      },
    ) as Promise<string>;
  };
}

/** Span typu AGENT wokół całej odpowiedzi asystenta. */
export async function traceAgent<T>(
  name: string,
  inputs: Record<string, unknown>,
  fn: () => Promise<T>,
  summarize: (result: T) => Record<string, unknown>,
  tags: Record<string, string> = {},
): Promise<T> {
  if (!enabled) return fn();
  return mlflow.withSpan(
    async (span) => {
      if (Object.keys(tags).length) mlflow.updateCurrentTrace({ tags });
      const result = await fn();
      span.setOutputs(summarize(result));
      return result;
    },
    { name, spanType: mlflow.SpanType.AGENT, inputs },
  ) as Promise<T>;
}

export async function flushTracing() {
  if (enabled) await mlflow.flushTraces();
}
