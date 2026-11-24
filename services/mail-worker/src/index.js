// Cloudflare Email Worker dla kontakt@sviniarskico.com.
//
// Wiadomość od klienta trafia na skrzynkę właściciela (FORWARD_TO) jako
// estetyczny mail z logo Sviniarski & Co.: od kogo, temat, data, treść,
// załączniki i przycisk „Odpowiedz”. „Odpowiedz” w poczcie też trafia do
// nadawcy (Reply-To). Gdy coś pójdzie nie tak, oryginał jest przekazywany
// bez zmian — żadna wiadomość nie ginie.
//
// Sekrety (wrangler secret put): FORWARD_TO, RESEND_API_KEY.

import PostalMime from 'postal-mime';
import { CONTACT, notificationSubject, renderNotificationHtml, renderNotificationText, senderVerified } from './message.js';

/** Resend przyjmuje do 40 MB po zakodowaniu base64 — zostawiamy zapas. */
const MAX_ATTACHMENTS_BYTES = 25 * 1024 * 1024;

export default {
  async email(message, env) {
    try {
      await sendNotification(message, env);
    } catch (e) {
      console.error('notification failed, forwarding original', e);
      await message.forward(env.FORWARD_TO);
    }
  },
};

async function sendNotification(message, env) {
  if (!env.RESEND_API_KEY || !env.FORWARD_TO) throw new Error('missing secrets');

  const email = await PostalMime.parse(message.raw);
  const fromAddress = email.from?.address || message.from;
  const fromName = email.from?.name || '';
  const replyTo = email.replyTo?.[0]?.address || fromAddress;

  const files = (email.attachments ?? []).filter((a) => a.disposition !== 'inline' || a.filename);
  const totalBytes = files.reduce((n, a) => n + (a.content?.byteLength ?? 0), 0);
  const attachmentsOmitted = totalBytes > MAX_ATTACHMENTS_BYTES;

  const data = {
    fromName,
    fromAddress,
    to: message.to || CONTACT,
    subject: email.subject,
    date: email.date,
    text: email.text,
    html: email.html,
    verified: senderVerified(message.headers.get('authentication-results')),
    attachments: files.map((a) => ({ filename: a.filename, size: a.content?.byteLength ?? 0 })),
    attachmentsOmitted,
  };

  const res = await fetch('https://api.resend.com/emails', {
    method: 'POST',
    headers: { Authorization: `Bearer ${env.RESEND_API_KEY}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({
      from: `Sviniarski & Co. <${CONTACT}>`,
      to: [env.FORWARD_TO],
      reply_to: fromName ? `${fromName.replace(/["\r\n]/g, '')} <${replyTo}>` : replyTo,
      subject: notificationSubject(email.subject, fromName, fromAddress),
      html: renderNotificationHtml(data),
      text: renderNotificationText(data),
      attachments: attachmentsOmitted
        ? undefined
        : files.map((a) => ({
            filename: a.filename || 'plik',
            content: toBase64(a.content),
            content_type: a.mimeType,
          })),
    }),
  });
  if (!res.ok) throw new Error(`Resend ${res.status}: ${await res.text()}`);

  // Za duże załączniki: dodatkowo oryginał, żeby niczego nie zgubić.
  if (attachmentsOmitted) await message.forward(env.FORWARD_TO);
}

function toBase64(content) {
  const bytes = content instanceof Uint8Array ? content : new Uint8Array(content);
  let bin = '';
  for (let i = 0; i < bytes.length; i += 0x8000) bin += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
  return btoa(bin);
}
