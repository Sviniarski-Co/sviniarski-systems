import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mfaSatisfied, tokenAal } from './mfa.ts';

const jwt = (claims: object) =>
  ['e30', Buffer.from(JSON.stringify(claims)).toString('base64url'), 'sig'].join('.');

test('aal odczytany z tokenu', () => {
  assert.equal(tokenAal(jwt({ aal: 'aal2' })), 'aal2');
  assert.equal(tokenAal('zepsuty'), undefined);
  assert.equal(tokenAal('a.###.c'), undefined);
});

test('konto bez 2FA: wystarczy hasło', () => {
  assert.equal(mfaSatisfied({ factors: [] }, jwt({ aal: 'aal1' })), true);
  assert.equal(mfaSatisfied({}, jwt({ aal: 'aal1' })), true);
  // Rozpoczęte, ale niepotwierdzone włączanie nie blokuje konta.
  assert.equal(mfaSatisfied({ factors: [{ status: 'unverified' }] }, jwt({ aal: 'aal1' })), true);
});

test('konto z 2FA: wymagany kod (aal2)', () => {
  const user = { factors: [{ status: 'verified' }] };
  assert.equal(mfaSatisfied(user, jwt({ aal: 'aal1' })), false);
  assert.equal(mfaSatisfied(user, jwt({})), false);
  assert.equal(mfaSatisfied(user, jwt({ aal: 'aal2' })), true);
});
