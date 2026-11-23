import { createHmac, timingSafeEqual } from 'node:crypto';

/**
 * Podpisany parametr `state` dla OAuth. Zawiera użytkownika, dom i adres
 * powrotu do aplikacji; podpis HMAC chroni przed podmianą (CSRF),
 * a znacznik czasu ogranicza ważność do 10 minut.
 */
export interface OAuthState {
  userId: string;
  homeId: string;
  provider: string;
  redirect: string;
  iat: number;
}

const MAX_AGE_MS = 10 * 60_000;

export function signState(secret: string, state: Omit<OAuthState, 'iat'>, now = Date.now()) {
  const payload = Buffer.from(JSON.stringify({ ...state, iat: now })).toString('base64url');
  const sig = createHmac('sha256', secret).update(payload).digest('base64url');
  return `${payload}.${sig}`;
}

export function verifyState(secret: string, value: string, now = Date.now()): OAuthState {
  const [payload, sig] = value.split('.');
  if (!payload || !sig) throw new Error('invalid_state');
  const expected = createHmac('sha256', secret).update(payload).digest();
  const given = Buffer.from(sig, 'base64url');
  if (given.length !== expected.length || !timingSafeEqual(given, expected)) {
    throw new Error('invalid_state');
  }
  const state = JSON.parse(Buffer.from(payload, 'base64url').toString('utf8')) as OAuthState;
  if (now - state.iat > MAX_AGE_MS) throw new Error('expired_state');
  return state;
}
