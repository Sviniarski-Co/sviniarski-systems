import type { Config } from '../config.ts';

export interface ChatMessage {
  role: 'system' | 'user' | 'assistant';
  content: string;
}

export type ChatFn = (messages: ChatMessage[]) => Promise<string>;

export class LlmError extends Error {
  constructor(
    readonly status: number,
    message: string,
  ) {
    super(message);
  }
}

/** Adres i klucz API zgodnego z OpenAI. Domyślnie Cloudflare Workers AI. */
export function llmEndpoint(config: Config): { url: string; key: string } | null {
  if (config.AI_BASE_URL) {
    return { url: config.AI_BASE_URL.replace(/\/+$/, ''), key: config.AI_API_KEY ?? '' };
  }
  if (config.CLOUDFLARE_ACCOUNT_ID && config.CLOUDFLARE_AI_TOKEN) {
    return {
      url: `https://api.cloudflare.com/client/v4/accounts/${config.CLOUDFLARE_ACCOUNT_ID}/ai/v1`,
      key: config.CLOUDFLARE_AI_TOKEN,
    };
  }
  return null;
}

/**
 * Klient czatu (POST /chat/completions). Celowo bez „tools” — format
 * wywołań narzędzi różni się między dostawcami, więc model odpowiada
 * JSON-em, który Hub sam waliduje (zob. protocol.ts).
 */
export function createChat(config: Config, fetchImpl: typeof fetch = fetch): ChatFn | null {
  const endpoint = llmEndpoint(config);
  if (!endpoint) return null;

  return async (messages) => {
    const res = await fetchImpl(`${endpoint.url}/chat/completions`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        ...(endpoint.key ? { authorization: `Bearer ${endpoint.key}` } : {}),
      },
      body: JSON.stringify({
        model: config.AI_MODEL,
        messages,
        temperature: 0.2,
        max_tokens: 800,
      }),
      signal: AbortSignal.timeout(30_000),
    });
    if (!res.ok) {
      // Treści błędu nie logujemy — mogłaby zawierać fragment rozmowy.
      throw new LlmError(res.status, `llm_http_${res.status}`);
    }
    const json = (await res.json()) as {
      choices?: Array<{ message?: { content?: string | null } }>;
      result?: { response?: string };
    };
    return json.choices?.[0]?.message?.content ?? json.result?.response ?? '';
  };
}
