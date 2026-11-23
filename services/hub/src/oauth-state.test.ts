import { test } from 'node:test';
import assert from 'node:assert/strict';
import { signState, verifyState } from './oauth-state.ts';

const base = { userId: 'u', homeId: 'h', provider: 'supla', redirect: 'http://localhost:5173' };

test('poprawny state przechodzi weryfikację', () => {
  const s = signState('secret', base, 1000);
  assert.deepEqual(verifyState('secret', s, 2000), { ...base, iat: 1000 });
});

test('podmieniony lub obcy state jest odrzucany', () => {
  const s = signState('secret', base);
  assert.throws(() => verifyState('other', s));
  const [, sig] = s.split('.');
  const forged = Buffer.from(JSON.stringify({ ...base, userId: 'x', iat: Date.now() })).toString('base64url');
  assert.throws(() => verifyState('secret', `${forged}.${sig}`));
});

test('przeterminowany state', () => {
  const s = signState('secret', base, 0);
  assert.throws(() => verifyState('secret', s, 11 * 60_000), /expired/);
});
