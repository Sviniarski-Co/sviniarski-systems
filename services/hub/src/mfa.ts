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

/** Poziom „aal” z tokenu (token jest już zweryfikowany przez Supabase). */
export function tokenAal(token: string): string | undefined {
  const part = token.split('.')[1];
  if (!part) return undefined;
  try {
    const payload = JSON.parse(Buffer.from(part, 'base64url').toString('utf8')) as { aal?: unknown };
    return typeof payload.aal === 'string' ? payload.aal : undefined;
  } catch {
    return undefined;
  }
}

/** Czy sesja spełnia wymagania 2FA danego konta. */
export function mfaSatisfied(user: UserLike, token: string): boolean {
  const enrolled = (user.factors ?? []).some((f) => f.status === 'verified');
  return !enrolled || tokenAal(token) === 'aal2';
}
