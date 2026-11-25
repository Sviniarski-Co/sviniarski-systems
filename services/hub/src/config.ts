import { z } from 'zod';

/**
 * Konfiguracja Huba. Na Cloudflare: zmienne z wrangler.toml ([vars]) i sekrety
 * (`wrangler secret put`); lokalnie `wrangler dev` czyta plik `.env`.
 */
const schema = z.object({
  /** Dozwolone originy klienta (oddzielone przecinkami). */
  CORS_ORIGINS: z.string().default('http://localhost:5173'),
  /** Publiczny adres Huba — do redirect_uri OAuth. */
  HUB_PUBLIC_URL: z.string().url().default('http://localhost:8787'),
  /** Co ile sekund odpytywać dostawców bez powiadomień (Supla). */
  SYNC_INTERVAL_SECONDS: z.coerce.number().min(5).default(15),
  /** Co ile minut zapisywać odczyty liczników i czujników do historii. */
  SAMPLE_INTERVAL_MINUTES: z.coerce.number().min(1).default(5),

  SUPABASE_URL: z.string().url().optional(),
  /** Klucz secret/service role — TYLKO w Hubie, nigdy w aplikacji klienckiej. */
  SUPABASE_SECRET_KEY: z.string().optional(),

  /** 32 bajty w base64 — klucz do szyfrowania tokenów integracji. */
  ENCRYPTION_KEY: z.string().optional(),

  SUPLA_CLIENT_ID: z.string().optional(),
  SUPLA_CLIENT_SECRET: z.string().optional(),
  EWELINK_APP_ID: z.string().optional(),
  EWELINK_APP_SECRET: z.string().optional(),
  EWELINK_REGION: z.enum(['eu', 'us', 'as', 'cn']).default('eu'),
  /** Imou Open Platform (konto instalatora): open.imoulife.com → My App → App Information. */
  IMOU_APP_ID: z.string().optional(),
  IMOU_APP_SECRET: z.string().optional(),
  /** Logowanie klientów kontem Imou: projekt OAuth w konsoli (strona logowania H5, Access/Secret Key). */
  IMOU_OAUTH_URL: z.string().url().optional(),
  IMOU_OAUTH_AK: z.string().optional(),
  IMOU_OAUTH_SK: z.string().optional(),

  // Asystent AI — dowolne API zgodne z OpenAI (domyślnie Cloudflare Workers AI).
  CLOUDFLARE_ACCOUNT_ID: z.string().optional(),
  CLOUDFLARE_AI_TOKEN: z.string().optional(),
  /** Nadpisanie adresu API (np. Groq lub lokalna Ollama); domyślnie Cloudflare. */
  AI_BASE_URL: z.string().url().optional(),
  AI_API_KEY: z.string().optional(),
  // Mistral Small 3.1: ~1 s odpowiedzi, dobry polski, bez ukrytego „myślenia”.
  AI_MODEL: z.string().default('@cf/mistralai/mistral-small-3.1-24b-instruct'),
  /** Limit pytań do AI na użytkownika w oknie 10 minut (chroni darmowy limit). */
  AI_RATE_LIMIT: z.coerce.number().default(30),

  /** MLflow (tylko ewaluacje uruchamiane lokalnie: npm run eval). */
  MLFLOW_TRACKING_URI: z.string().url().optional(),
  MLFLOW_EXPERIMENT: z.string().default('sviniarski-assistant'),
});

export type Config = z.infer<typeof schema>;

/** Puste wartości traktujemy jak brak (np. `SUPLA_CLIENT_ID=` w .env). */
export function parseConfig(env: Record<string, unknown>): Config {
  const clean = Object.fromEntries(
    Object.entries(env).filter(([, v]) => typeof v === 'string' && v.trim() !== ''),
  );
  return schema.parse(clean);
}

export const corsOriginsOf = (config: Config) =>
  config.CORS_ORIGINS.split(',').map((s) => s.trim()).filter(Boolean);
