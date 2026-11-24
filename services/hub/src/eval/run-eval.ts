/**
 * Ewaluacja asystenta AI na prawdziwym modelu i zapis wynikĂłw w MLflow.
 *
 *   npm run eval                       # domyĹ›lny model z .env
 *   npm run eval -- --model @cf/...    # inny model do porĂłwnania
 *
 * Wymaga: CLOUDFLARE_ACCOUNT_ID / CLOUDFLARE_AI_TOKEN (lub AI_BASE_URL) oraz
 * MLFLOW_TRACKING_URI (bez niego wyniki sÄ… tylko wypisywane w konsoli).
 * UĹĽywa wyĹ‚Ä…cznie wymyĹ›lonych domĂłw z cases.ts â€” ĹĽadnych danych uĹĽytkownikĂłw.
 */
import { createHash } from 'node:crypto';
import { parseConfig } from '../config.ts';

const config = parseConfig(process.env);
import { createChat } from '../assistant/llm.ts';
import { runAssistant, systemPrompt } from '../assistant/assistant.ts';
import { buildContext } from '../assistant/context.ts';
import { MlflowRest, flushTracing, initTracing, traceAgent, tracedChat } from '../observability/mlflow.ts';
import { CASES, HOME } from './cases.ts';
import { actionsOf, encodeCommand, scoreCase, summarize, type CaseScore } from './score.ts';

const argModel = process.argv.indexOf('--model');
const model = argModel > 0 ? process.argv[argModel + 1] : config.AI_MODEL;
const rawChat = createChat({ ...config, AI_MODEL: model });
if (!rawChat) {
  console.error('Brak konfiguracji AI (CLOUDFLARE_ACCOUNT_ID / CLOUDFLARE_AI_TOKEN).');
  process.exit(1);
}

const tracking = config.MLFLOW_TRACKING_URI;
const experimentName = `${config.MLFLOW_EXPERIMENT}-eval`;
// Ewaluacja dotyczy wymyĹ›lonego domu, wiÄ™c w Ĺ›ladach zapisujemy peĹ‚nÄ… treĹ›Ä‡.
await initTracing({ trackingUri: tracking, experiment: experimentName, traceContent: true });
const chat = tracedChat(rawChat, model);

// Wersja instrukcji = skrĂłt treĹ›ci promptu, ĹĽeby porĂłwnywaÄ‡ zmiany w MLflow.
const promptVersion = createHash('sha256')
  .update(systemPrompt('pl', buildContext(HOME).text))
  .digest('hex')
  .slice(0, 12);

const scores: CaseScore[] = [];
for (const c of CASES) {
  const executed: string[] = [];
  const t0 = Date.now();
  try {
    const result = await traceAgent(
      `eval.${c.id}`,
      { case: c.id, category: c.category, messages: c.messages },
      () =>
        runAssistant(
          {
            chat,
            snapshot: HOME,
            canControl: true,
            executeDevice: async (id, cmd) => void executed.push(encodeCommand(id, cmd)),
            runScene: async (id) => void executed.push(`scene:${id}`),
          },
          { locale: c.locale, messages: c.messages },
        ),
      (r) => ({ reply: r.reply, executed, client: r.clientActions }),
      { eval_case: c.id, category: c.category, model },
    );
    const s = scoreCase(c, actionsOf(executed, result), result.reply, Date.now() - t0);
    scores.push(s);
    console.log(`${s.pass ? 'PASS' : 'FAIL'} ${c.id.padEnd(18)} ${String(s.latencyMs).padStart(5)} ms  [${s.actual.join(', ')}]  ${s.reply.slice(0, 70)}`);
  } catch (e) {
    const s = scoreCase(c, ['error'], '', Date.now() - t0);
    scores.push({ ...s, pass: false, reply: `ERROR ${(e as Error).message}` });
    console.log(`FAIL ${c.id.padEnd(18)} ERROR ${(e as Error).message}`);
  }
}
await flushTracing();

const metrics = summarize(scores);
console.log('\n' + Object.entries(metrics).map(([k, v]) => `${k}: ${Number.isInteger(v) ? v : v.toFixed(3)}`).join('\n'));

if (tracking) {
  const client = new MlflowRest(tracking);
  const experimentId = await client.experimentId(experimentName);
  const { runId, artifactUri } = await client.createRun(experimentId, `${model.split('/').pop()} Â· ${promptVersion}`, {
    'mlflow.source.name': 'services/hub/src/eval/run-eval.ts',
    model,
  });
  await client.logBatch(
    runId,
    { model, prompt_version: promptVersion, cases: CASES.length, temperature: 0.2, provider: config.AI_BASE_URL ? 'custom' : 'cloudflare-workers-ai' },
    metrics,
  );
  await client.logArtifact(artifactUri, 'results.json', JSON.stringify(scores, null, 2));
  await client.logArtifact(artifactUri, 'system_prompt.txt', systemPrompt('pl', buildContext(HOME).text), 'text/plain');
  await client.finishRun(runId);
  console.log(`\nZapisano w MLflow: ${tracking}/#/experiments/${experimentId}/runs/${runId}`);
}
