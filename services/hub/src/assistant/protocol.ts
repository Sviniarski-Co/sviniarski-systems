import { z } from 'zod';
import { commandSchema } from '../commands.ts';

/**
 * Kontrakt odpowiedzi modelu. Model nie wykonuje niczego sam — zwraca
 * propozycje akcji, które Hub waliduje, mapuje z aliasów na prawdziwe
 * identyfikatory i wykonuje tylko, jeśli użytkownik ma uprawnienia.
 */

export const SCREENS = ['dashboard', 'rooms', 'devices', 'scenes', 'integrations', 'automations', 'history', 'settings'] as const;
export const SETTINGS = [
  'high_contrast',
  'underline',
  'reduce_motion',
  'text_larger',
  'text_smaller',
  'theme_light',
  'theme_dark',
  'theme_black',
] as const;

const actionSchema = z.discriminatedUnion('type', [
  z.object({ type: z.literal('device'), device: z.string(), command: commandSchema }),
  z.object({ type: z.literal('scene'), scene: z.string() }),
  z.object({ type: z.literal('navigate'), screen: z.enum(SCREENS), room: z.string().optional() }),
  z.object({ type: z.literal('setting'), name: z.enum(SETTINGS), value: z.boolean().optional() }),
]);

export type AssistantAction = z.infer<typeof actionSchema>;

export interface ParsedResponse {
  reply: string;
  actions: AssistantAction[];
}

/** Wyciąga pierwszy obiekt JSON z tekstu (modele lubią dodać ``` albo komentarz). */
function extractJson(text: string): unknown {
  const fenced = text.match(/```(?:json)?\s*([\s\S]*?)```/i);
  const candidate = fenced ? fenced[1] : text;
  const start = candidate.indexOf('{');
  const end = candidate.lastIndexOf('}');
  if (start < 0 || end <= start) return null;
  try {
    return JSON.parse(candidate.slice(start, end + 1));
  } catch {
    return null;
  }
}

/**
 * Odporny parser: nieprawidłowe akcje odrzuca pojedynczo, a gdy model
 * w ogóle nie odpowie JSON-em, traktuje cały tekst jako odpowiedź.
 */
export function parseResponse(text: string): ParsedResponse {
  const json = extractJson(text) as { reply?: unknown; actions?: unknown } | null;
  if (!json || typeof json !== 'object') {
    // Ucięty lub zepsuty JSON: wyciągamy samo pole "reply", a surowego
    // JSON-a nigdy nie pokazujemy użytkownikowi.
    const partial = text.match(/"reply"\s*:\s*"((?:[^"\\]|\\.)*)/);
    if (partial) {
      let reply = partial[1].replace(/\\$/, '');
      try {
        reply = JSON.parse(`"${reply}"`);
      } catch {
        reply = reply.replace(/\\n/g, ' ').replace(/\\"/g, '"');
      }
      return { reply: reply.trim().slice(0, 1500), actions: [] };
    }
    if (text.includes('{')) return { reply: '', actions: [] };
    return { reply: text.trim().slice(0, 1500), actions: [] };
  }
  const reply = typeof json.reply === 'string' ? json.reply.trim().slice(0, 1500) : '';
  const actions: AssistantAction[] = [];
  if (Array.isArray(json.actions)) {
    for (const a of json.actions.slice(0, 10)) {
      const parsed = actionSchema.safeParse(a);
      if (parsed.success) actions.push(parsed.data);
    }
  }
  return { reply, actions };
}
