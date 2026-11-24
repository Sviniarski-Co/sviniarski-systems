/**
 * Logowanie dwuetapowe (TOTP) w Hubie.
 *
 * Supabase podnosi sesję do „aal2” dopiero po kodzie z aplikacji
 * uwierzytelniającej. Konto z włączonym 2FA, które zalogowało się samym
 * hasłem (aal1), nie może sterować urządzeniami ani pytać asystenta —
 * tak samo jak baza danych nie pokaże mu żadnych danych.
 */

interface FactorLike {
  status?: string | null;
}

interface UserLike {
  factors?: FactorLike[] | null;
}

function claims(token: string): Record<string, unknown> {
  const part = token.split('.')[1];
  if (!part) return {};
  try {
    return JSON.parse(Buffer.from(part, 'base64url').toString('utf8')) as Record<string, unknown>;
  } catch {
    return {};
  }
}

/** Poziom „aal” z tokenu (token jest już zweryfikowany przez Supabase). */
export function tokenAal(token: string): string | undefined {
  const aal = claims(token).aal;
  return typeof aal === 'string' ? aal : undefined;
}

/**
 * Czy sesja powstała z hasłem konta (amr: password). Sesja z Google /
 * Facebook / Microsoft musi mieć potwierdzone połączenie z kontem — patrz
 * migracja 20261201000000_account_linking.sql.
 */
export function tokenUsedPassword(token: string): boolean {
  const amr = claims(token).amr;
  return Array.isArray(amr) && amr.some((m) => (m as { method?: unknown })?.method === 'password');
}

/** Czy sesja spełnia wymagania 2FA danego konta. */
export function mfaSatisfied(user: UserLike, token: string): boolean {
  const enrolled = (user.factors ?? []).some((f) => f.status === 'verified');
  return !enrolled || tokenAal(token) === 'aal2';
}
