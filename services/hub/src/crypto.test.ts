import { test } from 'node:test';
import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { createVault } from './crypto.ts';

test('szyfrowanie i odszyfrowanie tokenów', () => {
  const vault = createVault(randomBytes(32).toString('base64'));
  const secret = { access_token: 'abc', refresh_token: 'def', expires_at: 123 };
  const enc = vault.encrypt(secret);
  assert.notEqual(enc.includes('abc'), true);
  assert.deepEqual(vault.decrypt(enc), secret);
});

test('zmieniony szyfrogram jest odrzucany', () => {
  const vault = createVault(randomBytes(32).toString('base64'));
  const enc = Buffer.from(vault.encrypt({ a: 1 }), 'base64');
  enc[enc.length - 1] ^= 0xff;
  assert.throws(() => vault.decrypt(enc.toString('base64')));
});

test('zły rozmiar klucza', () => {
  assert.throws(() => createVault(randomBytes(16).toString('base64')));
});
