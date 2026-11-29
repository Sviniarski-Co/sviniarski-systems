/**
 * Ewaluacja asystenta AI na prawdziwym modelu.
 *
 *   npm run eval                       # domyślny model z .env
 *   npm run eval -- --model @cf/...    # inny model do porównania
 *
 * Wymaga: CLOUDFLARE_ACCOUNT_ID / CLOUDFLARE_AI_TOKEN (lub AI_BASE_URL).
 * Wyniki są wypisywane w konsoli i zapisywane do eval-results/<model>-<prompt>.json.
 * Używa wyłącznie wymyślonych domów z cases.ts — żadnych danych użytkowników.
 */
import { createHash } from 'node:crypto';
import { mkdirSync, writeFileSync } from 'node:fs';
import { parseConfig } from '../config.ts';
import { createChat } from '../assistant/llm.ts';
import { runAssistant, systemPrompt } from '../assistant/assistant.ts';
import { buildContext } from '../assistant/context.ts';
import { CASES, HOME } from './cases.ts';
import { actionsOf, encodeCommand, scoreCase, summarize, type CaseScore } from './score.ts';

const config = parseConfig(process.env);
const argModel = process.argv.indexOf('--model');
const model = argModel > 0 ? process.argv[argModel + 1] : config.AI_MODEL;
const chat = createChat({ ...config, AI_MODEL: model });
if (!chat) {
  console.error('Brak konfiguracji AI (CLOUDFLARE_ACCOUNT_ID / CLOUDFLARE_AI_TOKEN).');
  process.exit(1);
}

// Wersja instrukcji = skrót treści promptu, żeby porównywać zmiany.
const promptVersion = createHash('sha256')
  .update(systemPrompt('pl', buildContext(HOME).text))
  .digest('hex')
  .slice(0, 12);

const scores: CaseScore[] = [];
for (const c of CASES) {
  const executed: string[] = [];
  const t0 = Date.now();
  try {
    const result = await runAssistant(
      {
        chat,
        snapshot: HOME,
        canControl: true,
        executeDevice: async (id, cmd) => void executed.push(encodeCommand(id, cmd)),
        runScene: async (id) => void executed.push(`scene:${id}`),
      },
      { locale: c.locale, messages: c.messages },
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

const metrics = summarize(scores);
console.log('\n' + Object.entries(metrics).map(([k, v]) => `${k}: ${Number.isInteger(v) ? v : v.toFixed(3)}`).join('\n'));

mkdirSync('eval-results', { recursive: true });
const file = `eval-results/${model.split('/').pop()}-${promptVersion}.json`;
writeFileSync(file, JSON.stringify({ model, promptVersion, metrics, scores }, null, 2));
console.log(`\nZapisano: ${file}`);
