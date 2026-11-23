import { z } from 'zod';

const schema = z.object({
  PORT: z.coerce.number().default(8787),
  HOST: z.string().default('0.0.0.0'),
  /** Dozwolone originy klienta (oddzielone przecinkami). */
  CORS_ORIGINS: z.string().default('http://localhost:5173'),
  /** Publiczny adres Huba (np. przez Cloudflare Tunnel) — do redirect_uri OAuth. */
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

  // Asystent AI — dowolne API zgodne z OpenAI (domyślnie Cloudflare Workers AI).
  CLOUDFLARE_ACCOUNT_ID: z.string().optional(),
  CLOUDFLARE_AI_TOKEN: z.string().optional(),
  /** Nadpisanie adresu API (np. Groq lub lokalna Ollama); domyślnie Cloudflare. */
  AI_BASE_URL: z.string().url().optional(),
  AI_API_KEY: z.string().optional(),
  // Mistral Small 3.1: ~1 s odpowiedzi, dobry polski, bez ukrytego „myślenia”.
  AI_MODEL: z.string().default('@cf/mistralai/mistral-small-3.1-24b-instruct'),
  /** Serwis analityki (FastAPI) — dane do wykresów, prognozy, anomalie. */
  ANALYTICS_URL: z.string().url().optional(),
  ANALYTICS_TOKEN: z.string().optional(),
  /** MLflow: śledzenie wywołań asystenta i ewaluacje (opcjonalne). */
  MLFLOW_TRACKING_URI: z.string().url().optional(),
  MLFLOW_EXPERIMENT: z.string().default('sviniarski-assistant'),
  /** true = zapisuj treść rozmów w śladach. Domyślnie tylko liczby (prywatność). */
  MLFLOW_TRACE_CONTENT: z
    .enum(['true', 'false'])
    .default('false')
    .transform((v) => v === 'true'),
  /** Limit pytań do AI na użytkownika w oknie 10 minut (chroni darmowy limit). */
  AI_RATE_LIMIT: z.coerce.number().default(30),
});

export type Config = z.infer<typeof schema>;

export const config: Config = schema.parse(process.env);

export const corsOrigins = config.CORS_ORIGINS.split(',').map((s) => s.trim());
