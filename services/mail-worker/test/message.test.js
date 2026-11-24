import assert from 'node:assert/strict';
import { test } from 'node:test';
import PostalMime from 'postal-mime';
import {
  notificationSubject,
  renderNotificationHtml,
  renderNotificationText,
  senderVerified,
  textFromHtml,
} from '../src/message.js';

const raw = [
  'From: =?UTF-8?Q?Jan_Kowalski?= <jan@example.pl>',
  'To: kontakt@sviniarskico.com',
  'Subject: =?UTF-8?B?UHl0YW5pZSBvIGFwbGlrYWNqxJk=?=',
  'Date: Mon, 24 Nov 2026 15:30:00 +0100',
  'MIME-Version: 1.0',
  'Content-Type: text/plain; charset=utf-8',
  'Content-Transfer-Encoding: 8bit',
  '',
  'Dzień dobry,',
  'czy aplikacja obsługuje bramę Supla?',
  '',
].join('\r\n');

test('parsuje polską wiadomość i wstawia ją do maila', async () => {
  const email = await PostalMime.parse(raw);
  assert.equal(email.subject, 'Pytanie o aplikację');
  assert.equal(email.from.name, 'Jan Kowalski');
  const html = renderNotificationHtml({
    fromName: email.from.name,
    fromAddress: email.from.address,
    subject: email.subject,
    date: email.date,
    text: email.text,
  });
  assert.ok(html.includes('Pytanie o aplikację'));
  assert.ok(html.includes('czy aplikacja obsługuje bramę Supla?'));
  assert.ok(html.includes('Jan Kowalski'));
  assert.ok(html.includes('mailto:jan%40example.pl?subject=Re%3A%20Pytanie'));
  assert.ok(html.includes('company-email.png'));
  assert.ok(html.includes('24 listopada 2026'));
});

test('treść od nadawcy nie może wstrzyknąć HTML', () => {
  const html = renderNotificationHtml({
    fromName: '<img src=x onerror=alert(1)>',
    fromAddress: 'a@b.pl',
    subject: '<script>alert(1)</script>',
    text: '<b>pogrubienie</b>',
  });
  assert.ok(!html.includes('<script>alert'));
  assert.ok(!html.includes('<img src=x'));
  assert.ok(!html.includes('<b>pogrubienie</b>'));
  assert.ok(html.includes('&lt;b&gt;pogrubienie&lt;/b&gt;'));
});

test('nowe linie zostają w Gmailu (prawdziwe <br>)', async () => {
  const email = await PostalMime.parse(raw);
  const html = renderNotificationHtml({ fromAddress: 'jan@example.pl', text: email.text });
  assert.ok(html.includes('Dzień dobry,<br>\nczy aplikacja'));
  assert.ok(!html.includes('pre-wrap'));
});

test('sama wersja HTML zamienia się na czytelny tekst', () => {
  assert.equal(textFromHtml('<p>Ala</p><p>ma <b>kota</b> &amp; psa</p><style>x{}</style>'), 'Ala\nma kota & psa');
});

test('temat w skrzynce', () => {
  assert.equal(notificationSubject('Pytanie', 'Jan', 'jan@x.pl'), '[Kontakt] Pytanie · Jan');
  assert.equal(notificationSubject('', '', 'jan@x.pl'), '[Kontakt] (bez tematu) · jan@x.pl');
});

test('ostrzeżenie przy niepotwierdzonym nadawcy', () => {
  assert.equal(senderVerified('mx.cloudflare.net; spf=pass'), true);
  assert.equal(senderVerified('mx.cloudflare.net; spf=fail; dkim=none; dmarc=fail'), false);
  assert.equal(senderVerified(null), true);
  const html = renderNotificationHtml({ fromAddress: 'a@b.pl', text: 'x', verified: false });
  assert.ok(html.includes('Nie udało się potwierdzić nadawcy'));
  assert.match(renderNotificationText({ fromAddress: 'a@b.pl', text: 'x', verified: false }), /UWAGA/);
});

test('lista załączników', () => {
  const html = renderNotificationHtml({
    fromAddress: 'a@b.pl',
    text: 'x',
    attachments: [{ filename: 'faktura.pdf', size: 2048 }],
  });
  assert.ok(html.includes('Załączniki (1)'));
  assert.ok(html.includes('faktura.pdf · 2 KB'));
});
