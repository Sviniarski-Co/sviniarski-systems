/** Logi w formacie JSON — Cloudflare Workers Logs indeksuje pola. */
export interface Logger {
  info(msg: string, fields?: Record<string, unknown>): void;
  warn(msg: string, fields?: Record<string, unknown>): void;
  error(msg: string, fields?: Record<string, unknown>): void;
}

const errorFields = (fields?: Record<string, unknown>) => {
  if (!fields) return {};
  const out: Record<string, unknown> = { ...fields };
  if (fields.err instanceof Error) out.err = { message: fields.err.message, stack: fields.err.stack };
  return out;
};

export const log: Logger = {
  info: (msg, fields) => console.log(JSON.stringify({ level: 'info', msg, ...errorFields(fields) })),
  warn: (msg, fields) => console.warn(JSON.stringify({ level: 'warn', msg, ...errorFields(fields) })),
  error: (msg, fields) => console.error(JSON.stringify({ level: 'error', msg, ...errorFields(fields) })),
};
