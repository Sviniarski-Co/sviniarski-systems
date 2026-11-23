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

  ANTHROPIC_API_KEY: z.string().optional(),
});

export type Config = z.infer<typeof schema>;

export const config: Config = schema.parse(process.env);

export const corsOrigins = config.CORS_ORIGINS.split(',').map((s) => s.trim());
