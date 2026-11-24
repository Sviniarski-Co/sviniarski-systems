// Estetyczne powiadomienie o wiadomości na kontakt@sviniarskico.com.
// Czyste funkcje (bez Cloudflare), żeby dało się je testować w Node.

export const BRAND_URL =
  'https://juiaujfgmgpwuxspwugk.supabase.co/storage/v1/object/public/brand';
export const COMPANY_LOGO_URL = `${BRAND_URL}/company-email.png`;
export const CONTACT = 'kontakt@sviniarskico.com';

const C = {
  bg: '#F3F0EB',
  card: '#FFFFFF',
  border: '#E6E1DA',
  soft: '#F7F5F2',
  navy: '#0F2240',
  text: '#2B3746',
  label: '#6B7A8A',
  muted: '#8A96A3',
  copper: '#C17A4B',
  button: '#A8612F',
  warnBg: '#FFF4E5',
  warn: '#8A4B00',
};

export const escapeHtml = (s) =>
  String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);

const oneLine = (s) => String(s ?? '').replace(/[\r\n]+/g, ' ').trim();

/** Tekst z HTML, gdy nadawca nie dołączył wersji tekstowej. */
export function textFromHtml(html) {
  return String(html ?? '')
    .replace(/<(script|style|head)[\s\S]*?<\/\1>/gi, '')
    .replace(/<br\s*\/?>/gi, '\n')
    .replace(/<\/(p|div|li|tr|h[1-6])>/gi, '\n')
    .replace(/<li[^>]*>/gi, '• ')
    .replace(/<[^>]+>/g, '')
    .replace(/&nbsp;/g, ' ')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/&amp;/g, '&')
    .replace(/[ \t]+\n/g, '\n')
    .replace(/\n{3,}/g, '\n\n')
    .trim();
}

/**
 * Czy nadawca jest potwierdzony (SPF, DKIM albo DMARC zaliczone).
 * Brak nagłówka = nie wiemy, więc nie straszymy ostrzeżeniem.
 */
export function senderVerified(authResults) {
  const a = String(authResults ?? '').toLowerCase();
  if (!a) return true;
  return /(spf=pass|dkim=pass|dmarc=pass)/.test(a);
}

/** Temat w skrzynce: od razu widać, że to z formularza kontaktowego. */
export function notificationSubject(subject, fromName, fromAddress) {
  const who = oneLine(fromName) || oneLine(fromAddress);
  const s = oneLine(subject) || '(bez tematu)';
  const short = [...s].length > 140 ? [...s].slice(0, 140).join('') + '…' : s;
  return `[Kontakt] ${short} · ${who}`;
}

export function formatDate(date) {
  const d = date ? new Date(date) : new Date();
  if (Number.isNaN(d.getTime())) return '';
  return d.toLocaleString('pl-PL', {
    timeZone: 'Europe/Warsaw',
    day: 'numeric',
    month: 'long',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

/**
 * Treść jako HTML z prawdziwymi `<br>` — Gmail ignoruje `white-space: pre-wrap`,
 * więc same znaki nowej linii by znikały. Spacje na początku linii też zostają.
 */
export function bodyHtml(text) {
  return escapeHtml(String(text ?? '').replace(/\r\n?/g, '\n'))
    .split('\n')
    .map((line) => line.replace(/^ +/, (s) => '&nbsp;'.repeat(s.length)).replace(/ {2}/g, ' &nbsp;'))
    .join('<br>\n');
}

const formatSize = (bytes) =>
  bytes >= 1024 * 1024 ? `${(bytes / 1024 / 1024).toFixed(1)} MB` : `${Math.max(1, Math.round(bytes / 1024))} KB`;

function row(label, valueHtml) {
  return `
                <tr>
                  <td valign="top" style="padding:6px 14px 6px 0;width:72px;font-family:Arial,Helvetica,sans-serif;font-size:13px;line-height:20px;color:${C.label};white-space:nowrap;">${label}</td>
                  <td valign="top" style="padding:6px 0;font-family:Arial,Helvetica,sans-serif;font-size:15px;line-height:20px;color:${C.text};word-break:break-word;">${valueHtml}</td>
                </tr>`;
}

/**
 * HTML powiadomienia.
 * @param {{ fromName?: string, fromAddress: string, to?: string, subject?: string, date?: string,
 *           text?: string, html?: string, verified?: boolean,
 *           attachments?: { filename?: string, size?: number }[], attachmentsOmitted?: boolean }} m
 */
export function renderNotificationHtml(m, { logo = COMPANY_LOGO_URL, year = new Date().getFullYear() } = {}) {
  const name = oneLine(m.fromName);
  const addr = oneLine(m.fromAddress);
  const subject = oneLine(m.subject) || '(bez tematu)';
  const body = (m.text && m.text.trim()) || textFromHtml(m.html) || '(pusta wiadomość)';
  const replyHref = `mailto:${encodeURIComponent(addr)}?subject=${encodeURIComponent(/^re:/i.test(subject) ? subject : `Re: ${subject}`)}`;

  const fromHtml = name
    ? `<strong style="color:${C.navy};">${escapeHtml(name)}</strong><br><a href="mailto:${escapeHtml(addr)}" style="color:${C.button};text-decoration:none;">${escapeHtml(addr)}</a>`
    : `<a href="mailto:${escapeHtml(addr)}" style="color:${C.button};text-decoration:none;font-weight:bold;">${escapeHtml(addr)}</a>`;

  const attachments = m.attachments ?? [];
  const attachmentsHtml = attachments.length
    ? `
              <p style="margin:20px 0 8px;font-family:Arial,Helvetica,sans-serif;font-size:13px;line-height:20px;color:${C.label};">Załączniki (${attachments.length})${m.attachmentsOmitted ? ' – za duże, są w oryginale przesłanym osobno' : ' – w tym mailu'}</p>
              ${attachments
                .map(
                  (a) =>
                    `<span style="display:inline-block;margin:0 6px 6px 0;padding:7px 12px;background:${C.soft};border:1px solid ${C.border};border-radius:10px;font-family:Arial,Helvetica,sans-serif;font-size:13px;color:${C.text};">📎 ${escapeHtml(a.filename || 'plik')}${a.size ? ` · ${formatSize(a.size)}` : ''}</span>`,
                )
                .join('')}`
    : '';

  const warnHtml =
    m.verified === false
      ? `
              <p style="margin:0 0 20px;padding:12px 16px;background:${C.warnBg};border-radius:12px;font-family:Arial,Helvetica,sans-serif;font-size:13px;line-height:20px;color:${C.warn};">Nie udało się potwierdzić nadawcy (SPF/DKIM). Adres mógł zostać podszyty – zachowaj ostrożność z linkami i załącznikami.</p>`
      : '';

  return `<!DOCTYPE html>
<html lang="pl" xmlns="http://www.w3.org/1999/xhtml">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta http-equiv="X-UA-Compatible" content="IE=edge">
  <meta name="color-scheme" content="light">
  <meta name="supported-color-schemes" content="light">
  <title>Sviniarski &amp; Co.</title>
  <style>
    @media only screen and (max-width: 620px) {
      .card-pad { padding-left: 22px !important; padding-right: 22px !important; }
      .title { font-size: 22px !important; line-height: 28px !important; }
    }
  </style>
</head>
<body style="margin:0;padding:0;background:${C.bg};-webkit-text-size-adjust:100%;">
  <div style="display:none;max-height:0;overflow:hidden;opacity:0;mso-hide:all;">${escapeHtml(name || addr)}: ${escapeHtml([...body.replace(/\s+/g, ' ')].slice(0, 120).join(''))}&#8203;&nbsp;&#8203;&nbsp;&#8203;&nbsp;</div>
  <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" bgcolor="${C.bg}" style="background:${C.bg};">
    <tr>
      <td align="center" style="padding:36px 12px;">
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="max-width:600px;background:${C.card};border:1px solid ${C.border};border-radius:20px;">
          <tr>
            <td align="center" style="padding:36px 32px 6px;">
              <img src="${logo}" width="170" alt="Sviniarski &amp; Co." style="display:block;margin:0 auto;width:170px;max-width:170px;height:auto;border:0;outline:none;text-decoration:none;">
            </td>
          </tr>
          <tr>
            <td align="center" style="padding:14px 0 0;">
              <table role="presentation" cellpadding="0" cellspacing="0" border="0"><tr><td width="56" height="3" bgcolor="${C.copper}" style="font-size:0;line-height:0;border-radius:2px;">&nbsp;</td></tr></table>
            </td>
          </tr>
          <tr>
            <td class="card-pad" style="padding:22px 40px 36px;">
              <p style="margin:0 0 6px;font-family:Arial,Helvetica,sans-serif;font-size:12px;line-height:16px;letter-spacing:2px;text-transform:uppercase;color:${C.copper};text-align:center;">Nowa wiadomość · ${escapeHtml(m.to || CONTACT)}</p>
              <h1 class="title" style="margin:0 0 24px;font-family:Georgia,'Times New Roman',serif;font-size:26px;line-height:32px;font-weight:bold;color:${C.navy};text-align:center;word-break:break-word;">${escapeHtml(subject)}</h1>${warnHtml}
              <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="border-top:1px solid ${C.border};border-bottom:1px solid ${C.border};margin-bottom:22px;">
                <tr><td style="padding:10px 0;">
                  <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0">${row('Od', fromHtml)}${m.date ? row('Data', escapeHtml(formatDate(m.date))) : ''}
                  </table>
                </td></tr>
              </table>
              <div style="padding:20px 22px;background:${C.soft};border:1px solid ${C.border};border-radius:14px;font-family:Arial,Helvetica,sans-serif;font-size:15px;line-height:24px;color:${C.text};word-break:break-word;">${bodyHtml(body)}</div>${attachmentsHtml}
              <table role="presentation" cellpadding="0" cellspacing="0" border="0" align="center" style="margin:30px auto 0;">
                <tr>
                  <td align="center" bgcolor="${C.button}" style="border-radius:12px;">
                    <a href="${replyHref}" target="_blank" style="display:inline-block;padding:14px 32px;font-family:Arial,Helvetica,sans-serif;font-size:16px;font-weight:bold;line-height:20px;color:#FFFFFF;text-decoration:none;border-radius:12px;">Odpowiedz</a>
                  </td>
                </tr>
              </table>
              <p style="margin:16px 0 0;font-family:Arial,Helvetica,sans-serif;font-size:12px;line-height:18px;color:${C.muted};text-align:center;">Możesz też po prostu kliknąć „Odpowiedz” w poczcie – odpowiedź trafi do nadawcy.</p>
            </td>
          </tr>
        </table>
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="max-width:600px;">
          <tr>
            <td align="center" style="padding:22px 16px 0;">
              <p style="margin:0;font-family:Arial,Helvetica,sans-serif;font-size:12px;line-height:18px;color:${C.muted};">© ${year} Sviniarski &amp; Co. · wiadomość z adresu ${CONTACT}</p>
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>
`;
}

/** Wersja tekstowa powiadomienia. */
export function renderNotificationText(m) {
  const body = (m.text && m.text.trim()) || textFromHtml(m.html) || '(pusta wiadomość)';
  return [
    `Nowa wiadomość na ${m.to || CONTACT}`,
    '',
    `Od: ${oneLine(m.fromName) ? `${oneLine(m.fromName)} <${oneLine(m.fromAddress)}>` : oneLine(m.fromAddress)}`,
    m.date ? `Data: ${formatDate(m.date)}` : null,
    `Temat: ${oneLine(m.subject) || '(bez tematu)'}`,
    m.verified === false ? 'UWAGA: nie udało się potwierdzić nadawcy (SPF/DKIM).' : null,
    '',
    body,
    '',
    (m.attachments ?? []).length ? `Załączniki: ${m.attachments.map((a) => a.filename || 'plik').join(', ')}` : null,
  ]
    .filter((l) => l !== null)
    .join('\n');
}
