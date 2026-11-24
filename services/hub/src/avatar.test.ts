import { test } from 'node:test';
import assert from 'node:assert/strict';
import { allowedAvatarUrl, avatarCandidates, downloadAvatar, largerGooglePhoto, MAX_AVATAR_BYTES } from './avatar.ts';
import { tokenUsedPassword } from './mfa.ts';

test('zdjęcia tylko z serwerów Google i Facebooka, tylko https', () => {
  assert.ok(allowedAvatarUrl('https://lh3.googleusercontent.com/a/abc=s96-c'));
  assert.ok(allowedAvatarUrl('https://platform-lookaside.fbsbx.com/platform/profilepic/?asid=1'));
  assert.ok(allowedAvatarUrl('https://scontent.xx.fbcdn.net/v/p.jpg'));
  assert.equal(allowedAvatarUrl('http://lh3.googleusercontent.com/a/abc'), null);
  assert.equal(allowedAvatarUrl('https://evil.example/googleusercontent.com.jpg'), null);
  assert.equal(allowedAvatarUrl('https://googleusercontent.com.evil.example/x'), null);
  assert.equal(allowedAvatarUrl('http://169.254.169.254/latest'), null);
});

test('Google: większa wersja zdjęcia, bez duplikatów', () => {
  assert.equal(largerGooglePhoto('https://lh3.googleusercontent.com/a/abc=s96-c'), 'https://lh3.googleusercontent.com/a/abc=s256-c');
  const urls = avatarCandidates({
    user_metadata: { avatar_url: 'https://lh3.googleusercontent.com/a/abc=s96-c', picture: 'https://lh3.googleusercontent.com/a/abc=s96-c' },
    identities: [{ identity_data: { picture: 'https://evil.example/x.jpg' } }],
  });
  assert.deepEqual(urls.map((u) => u.href), ['https://lh3.googleusercontent.com/a/abc=s256-c']);
});

const fakeFetch = (body: Uint8Array, type: string, finalUrl = 'https://lh3.googleusercontent.com/a/x') =>
  (async () => {
    const res = new Response(body, { headers: { 'content-type': type } });
    Object.defineProperty(res, 'url', { value: finalUrl });
    return res;
  }) as unknown as typeof fetch;

test('pobieranie: tylko obrazy, limit rozmiaru, bez przekierowań na obce serwery', async () => {
  const url = new URL('https://lh3.googleusercontent.com/a/x');
  const ok = await downloadAvatar(url, fakeFetch(new Uint8Array([1, 2, 3]), 'image/jpeg'));
  assert.equal(ok?.ext, 'jpg');
  assert.equal(await downloadAvatar(url, fakeFetch(new Uint8Array([1]), 'text/html')), null);
  assert.equal(await downloadAvatar(url, fakeFetch(new Uint8Array(MAX_AVATAR_BYTES + 1), 'image/png')), null);
  assert.equal(await downloadAvatar(url, fakeFetch(new Uint8Array([1]), 'image/png', 'https://evil.example/x.png')), null);
});

test('sesja z hasłem vs. z platformą (amr)', () => {
  const token = (claims: object) => ['e30', Buffer.from(JSON.stringify(claims)).toString('base64url'), 'sig'].join('.');
  assert.equal(tokenUsedPassword(token({ amr: [{ method: 'password', timestamp: 1 }] })), true);
  assert.equal(tokenUsedPassword(token({ amr: [{ method: 'oauth', timestamp: 1 }, { method: 'totp', timestamp: 2 }] })), false);
  assert.equal(tokenUsedPassword(token({})), false);
});
