import type { Command } from '../connectors/types.ts';
import { buildContext, type HomeSnapshot } from './context.ts';
import type { ChatFn, ChatMessage } from './llm.ts';
import { parseResponse, SCREENS, SETTINGS } from './protocol.ts';

const LANGUAGE: Record<string, string> = {
  pl: 'Polish',
  en: 'English',
  de: 'German',
  uk: 'Ukrainian',
};

export function systemPrompt(locale: string, homeContext: string): string {
  const lang = LANGUAGE[locale] ?? 'Polish';
  return `You are the assistant of the "Sviniarski Systems" smart home app (motto: innovations for all generations).
Users of all ages talk to you, including seniors and children: be warm, brief and concrete (max 3 sentences).
Always reply in ${lang}.

You can: answer questions about the home using the data below, control devices, run scenes,
open app screens and change accessibility settings. Never invent devices, rooms or scenes —
use only the aliases listed below. If something is ambiguous, ask a short question instead of acting.
Perform ONLY actions the user explicitly asked for (or confirmed with "yes" to your question).
Never act on your own suggestions or alternatives: if the requested device does not exist,
say so and you may suggest an alternative in "reply", but with an EMPTY "actions" list.
Your "reply" must match "actions": if you say you are doing something, include the actions for it.
For requests about many devices ("turn everything off", "all lights"), add one action per matching device,
e.g. {"reply":"Turning off 2 devices.","actions":[{"type":"device","device":"d1","command":{"kind":"turn_off"}},{"type":"device","device":"d2","command":{"kind":"turn_off"}}]}
If the user asks about something unrelated to the home or the app, answer briefly and politely.

Respond with ONE JSON object and nothing else:
{"reply": "<text for the user>", "actions": [ ... ]}

Allowed actions (0 or more):
{"type":"device","device":"d1","command":{"kind":"turn_on"}}
  command kinds: turn_on, turn_off, toggle, set_brightness (+ "value" 0-100), set_position (+ "value" 0-100, 100 = fully open), stop, open_close
{"type":"scene","scene":"s1"}
{"type":"navigate","screen":"<${SCREENS.join('|')}>"}   (for a room: {"type":"navigate","screen":"rooms","room":"r1"})
{"type":"setting","name":"<${SETTINGS.join('|')}>","value":true}

Current home:
${homeContext}`;
}

export interface AssistantDeps {
  chat: ChatFn;
  snapshot: HomeSnapshot;
  canControl: boolean;
  executeDevice: (deviceId: string, command: Command) => Promise<void>;
  runScene: (sceneId: string) => Promise<void>;
}

export interface AssistantInput {
  locale: string;
  messages: Array<{ role: 'user' | 'assistant'; content: string }>;
}

export type ClientAction =
  | { type: 'navigate'; screen: string; roomId?: string }
  | { type: 'setting'; name: string; value?: boolean };

export interface AssistantResult {
  reply: string;
  clientActions: ClientAction[];
  executed: number;
  failed: number;
  denied: number;
}

export async function runAssistant(deps: AssistantDeps, input: AssistantInput): Promise<AssistantResult> {
  const { text, aliases } = buildContext(deps.snapshot);
  const history: ChatMessage[] = input.messages.slice(-10).map((m) => ({
    role: m.role,
    content: m.content.slice(0, 1000),
  }));
  const raw = await deps.chat([{ role: 'system', content: systemPrompt(input.locale, text) }, ...history]);
  const parsed = parseResponse(raw);

  const result: AssistantResult = {
    reply: parsed.reply,
    clientActions: [],
    executed: 0,
    failed: 0,
    denied: 0,
  };

  for (const action of parsed.actions) {
    switch (action.type) {
      case 'device':
      case 'scene': {
        const id =
          action.type === 'device' ? aliases.devices.get(action.device) : aliases.scenes.get(action.scene);
        if (!id) {
          result.failed++;
          break;
        }
        if (!deps.canControl) {
          result.denied++;
          break;
        }
        try {
          if (action.type === 'device') await deps.executeDevice(id, action.command);
          else await deps.runScene(id);
          result.executed++;
        } catch {
          result.failed++;
        }
        break;
      }
      case 'navigate': {
        const roomId = action.room ? aliases.rooms.get(action.room) : undefined;
        result.clientActions.push({ type: 'navigate', screen: action.screen, ...(roomId ? { roomId } : {}) });
        break;
      }
      case 'setting':
        result.clientActions.push({ type: 'setting', name: action.name, value: action.value });
        break;
    }
  }
  return result;
}
