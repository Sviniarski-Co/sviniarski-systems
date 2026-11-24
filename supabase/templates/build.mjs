// Generator szablonów e-mail dla Supabase Auth.
//
//   node supabase/templates/build.mjs                 → supabase/templates/*.html (do wklejenia w Supabase)
//   node supabase/templates/build.mjs --preview <dir> → podgląd z przykładowymi danymi, każdy język osobno
//
// Jeden układ, 6 rodzajów wiadomości, 4 języki. Język wybierany jest w szablonie
// na podstawie user_metadata.locale (aplikacja zapisuje go przy rejestracji);
// brak języka => polski.

import { mkdirSync, writeFileSync, copyFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));

/** Publiczne adresy logo (bucket „brand” w Supabase Storage). */
const BRAND_URL =
  process.env.EMAIL_BRAND_URL ?? 'https://juiaujfgmgpwuxspwugk.supabase.co/storage/v1/object/public/brand';
/** Na górze: logo aplikacji Sviniarski Systems. */
const LOGO_URL = `${BRAND_URL}/logo-email.png`;
/** W stopce: logo software house'u Sviniarski & Co. */
const COMPANY_LOGO_URL = `${BRAND_URL}/company-email.png`;

const LANGS = ['pl', 'en', 'de', 'uk'];

const C = {
  bg: '#F3F0EB',
  card: '#FFFFFF',
  border: '#E6E1DA',
  navy: '#0F2240',
  text: '#4F5B68',
  muted: '#8A96A3',
  copper: '#C17A4B',
  button: '#A8612F', // ciemniejsza miedź: kontrast AA z białym tekstem
};

// ───────────────────────── Teksty ─────────────────────────

const common = {
  fallback: {
    pl: 'Jeśli przycisk nie działa, skopiuj ten adres do przeglądarki:',
    en: 'If the button does not work, copy this address into your browser:',
    de: 'Falls die Schaltfläche nicht funktioniert, kopieren Sie diese Adresse in Ihren Browser:',
    uk: 'Якщо кнопка не працює, скопіюйте цю адресу в браузер:',
  },
  footer: {
    pl: 'Wiadomość wysłana automatycznie – prosimy na nią nie odpowiadać.',
    en: 'This is an automated message – please do not reply.',
    de: 'Dies ist eine automatische Nachricht – bitte nicht antworten.',
    uk: 'Це автоматичне повідомлення – будь ласка, не відповідайте на нього.',
  },
};

const messages = {
  confirmation: {
    subject: {
      pl: 'Potwierdź swoje konto w Sviniarski Systems',
      en: 'Confirm your Sviniarski Systems account',
      de: 'Bestätigen Sie Ihr Konto bei Sviniarski Systems',
      uk: 'Підтвердьте свій акаунт у Sviniarski Systems',
    },
    url: '{{ .ConfirmationURL }}',
    preheader: {
      pl: 'Jeszcze jeden krok – potwierdź adres e-mail.',
      en: 'One more step – confirm your e-mail address.',
      de: 'Nur noch ein Schritt – bestätigen Sie Ihre E-Mail-Adresse.',
      uk: 'Ще один крок – підтвердьте адресу електронної пошти.',
    },
    title: { pl: 'Witaj w domu!', en: 'Welcome home!', de: 'Willkommen zu Hause!', uk: 'Ласкаво просимо додому!' },
    body: {
      pl: 'Dziękujemy za założenie konta. Potwierdź adres e-mail, aby sterować całym domem z jednego miejsca – na każdym urządzeniu.',
      en: 'Thank you for creating an account. Confirm your e-mail address to control your whole home from one place – on every device.',
      de: 'Danke für Ihre Registrierung. Bestätigen Sie Ihre E-Mail-Adresse, um Ihr ganzes Zuhause von einem Ort aus zu steuern – auf jedem Gerät.',
      uk: 'Дякуємо за реєстрацію. Підтвердьте адресу електронної пошти, щоб керувати всім домом з одного місця – на кожному пристрої.',
    },
    button: { pl: 'Potwierdź adres e-mail', en: 'Confirm e-mail address', de: 'E-Mail-Adresse bestätigen', uk: 'Підтвердити адресу' },
    note: {
      pl: 'Jeśli to nie Ty zakładałeś konto, po prostu zignoruj tę wiadomość.',
      en: 'If you did not create an account, simply ignore this message.',
      de: 'Wenn Sie kein Konto erstellt haben, ignorieren Sie diese Nachricht einfach.',
      uk: 'Якщо ви не створювали акаунт, просто проігноруйте цей лист.',
    },
  },
  recovery: {
    subject: {
      pl: 'Ustaw nowe hasło – Sviniarski Systems',
      en: 'Set a new password – Sviniarski Systems',
      de: 'Neues Passwort festlegen – Sviniarski Systems',
      uk: 'Встановіть новий пароль – Sviniarski Systems',
    },
    url: '{{ .ConfirmationURL }}',
    preheader: {
      pl: 'Zmiana hasła do Twojego konta.',
      en: 'Reset the password for your account.',
      de: 'Passwort für Ihr Konto zurücksetzen.',
      uk: 'Зміна пароля до вашого акаунта.',
    },
    title: { pl: 'Ustaw nowe hasło', en: 'Set a new password', de: 'Neues Passwort festlegen', uk: 'Встановіть новий пароль' },
    body: {
      pl: 'Otrzymaliśmy prośbę o zmianę hasła do Twojego konta. Kliknij przycisk, aby ustawić nowe.',
      en: 'We received a request to reset the password for your account. Click the button to set a new one.',
      de: 'Wir haben eine Anfrage zum Zurücksetzen Ihres Passworts erhalten. Klicken Sie auf die Schaltfläche, um ein neues festzulegen.',
      uk: 'Ми отримали запит на зміну пароля до вашого акаунта. Натисніть кнопку, щоб встановити новий.',
    },
    button: { pl: 'Ustaw nowe hasło', en: 'Set new password', de: 'Neues Passwort festlegen', uk: 'Встановити пароль' },
    note: {
      pl: 'Jeśli to nie Ty, zignoruj tę wiadomość – Twoje hasło pozostanie bez zmian.',
      en: 'If this was not you, ignore this message – your password will stay the same.',
      de: 'Wenn Sie das nicht waren, ignorieren Sie diese Nachricht – Ihr Passwort bleibt unverändert.',
      uk: 'Якщо це були не ви, проігноруйте лист – ваш пароль не зміниться.',
    },
  },
  magic_link: {
    subject: {
      pl: 'Twój link do logowania – Sviniarski Systems',
      en: 'Your sign-in link – Sviniarski Systems',
      de: 'Ihr Anmeldelink – Sviniarski Systems',
      uk: 'Ваше посилання для входу – Sviniarski Systems',
    },
    url: '{{ .ConfirmationURL }}',
    preheader: {
      pl: 'Zaloguj się jednym kliknięciem.',
      en: 'Sign in with one click.',
      de: 'Mit einem Klick anmelden.',
      uk: 'Увійдіть одним натисканням.',
    },
    title: { pl: 'Zaloguj się', en: 'Sign in', de: 'Anmelden', uk: 'Увійдіть' },
    body: {
      pl: 'Kliknij przycisk, aby zalogować się bez hasła. Link jest jednorazowy i wkrótce wygaśnie.',
      en: 'Click the button to sign in without a password. The link can be used once and expires soon.',
      de: 'Klicken Sie auf die Schaltfläche, um sich ohne Passwort anzumelden. Der Link ist einmalig und läuft bald ab.',
      uk: 'Натисніть кнопку, щоб увійти без пароля. Посилання одноразове і скоро стане недійсним.',
    },
    button: { pl: 'Zaloguj się', en: 'Sign in', de: 'Anmelden', uk: 'Увійти' },
    note: {
      pl: 'Jeśli to nie Ty prosiłeś o link, zignoruj tę wiadomość.',
      en: 'If you did not request this link, ignore this message.',
      de: 'Wenn Sie diesen Link nicht angefordert haben, ignorieren Sie diese Nachricht.',
      uk: 'Якщо ви не запитували посилання, проігноруйте цей лист.',
    },
  },
  email_change: {
    subject: {
      pl: 'Potwierdź nowy adres e-mail – Sviniarski Systems',
      en: 'Confirm your new e-mail address – Sviniarski Systems',
      de: 'Bestätigen Sie Ihre neue E-Mail-Adresse – Sviniarski Systems',
      uk: 'Підтвердьте нову адресу e-mail – Sviniarski Systems',
    },
    url: '{{ .ConfirmationURL }}',
    preheader: {
      pl: 'Potwierdź zmianę adresu e-mail.',
      en: 'Confirm your new e-mail address.',
      de: 'Bestätigen Sie Ihre neue E-Mail-Adresse.',
      uk: 'Підтвердьте нову адресу електронної пошти.',
    },
    title: { pl: 'Nowy adres e-mail', en: 'New e-mail address', de: 'Neue E-Mail-Adresse', uk: 'Нова адреса пошти' },
    body: {
      pl: 'Poproszono o zmianę adresu e-mail konta z <strong>{{ .Email }}</strong> na <strong>{{ .NewEmail }}</strong>. Potwierdź, że to Ty.',
      en: 'A change of your account e-mail from <strong>{{ .Email }}</strong> to <strong>{{ .NewEmail }}</strong> was requested. Confirm it was you.',
      de: 'Es wurde eine Änderung der E-Mail-Adresse von <strong>{{ .Email }}</strong> zu <strong>{{ .NewEmail }}</strong> angefordert. Bestätigen Sie, dass Sie es waren.',
      uk: 'Надійшов запит на зміну адреси з <strong>{{ .Email }}</strong> на <strong>{{ .NewEmail }}</strong>. Підтвердьте, що це ви.',
    },
    button: { pl: 'Potwierdź zmianę', en: 'Confirm change', de: 'Änderung bestätigen', uk: 'Підтвердити зміну' },
    note: {
      pl: 'Jeśli to nie Ty, zignoruj tę wiadomość i zmień hasło.',
      en: 'If this was not you, ignore this message and change your password.',
      de: 'Wenn Sie das nicht waren, ignorieren Sie diese Nachricht und ändern Sie Ihr Passwort.',
      uk: 'Якщо це були не ви, проігноруйте лист і змініть пароль.',
    },
  },
  invite: {
    subject: {
      pl: 'Zaproszenie do Sviniarski Systems',
      en: 'Invitation to Sviniarski Systems',
      de: 'Einladung zu Sviniarski Systems',
      uk: 'Запрошення до Sviniarski Systems',
    },
    url: '{{ .ConfirmationURL }}',
    preheader: {
      pl: 'Ktoś zaprosił Cię do swojego domu.',
      en: 'You have been invited to a home.',
      de: 'Sie wurden in ein Zuhause eingeladen.',
      uk: 'Вас запросили до дому.',
    },
    title: { pl: 'Masz zaproszenie', en: 'You are invited', de: 'Sie sind eingeladen', uk: 'Вас запрошено' },
    body: {
      pl: 'Zostałeś zaproszony do wspólnego sterowania domem w aplikacji Sviniarski Systems. Przyjmij zaproszenie, aby założyć konto.',
      en: 'You have been invited to control a home together in the Sviniarski Systems app. Accept the invitation to create your account.',
      de: 'Sie wurden eingeladen, ein Zuhause gemeinsam in der App Sviniarski Systems zu steuern. Nehmen Sie die Einladung an, um Ihr Konto zu erstellen.',
      uk: 'Вас запросили спільно керувати домом у застосунку Sviniarski Systems. Прийміть запрошення, щоб створити акаунт.',
    },
    button: { pl: 'Przyjmij zaproszenie', en: 'Accept invitation', de: 'Einladung annehmen', uk: 'Прийняти запрошення' },
    note: {
      pl: 'Nie spodziewałeś się zaproszenia? Zignoruj tę wiadomość.',
      en: 'Not expecting an invitation? Ignore this message.',
      de: 'Keine Einladung erwartet? Ignorieren Sie diese Nachricht.',
      uk: 'Не очікували запрошення? Проігноруйте цей лист.',
    },
  },
  reauthentication: {
    subject: {
      pl: 'Kod weryfikacyjny – Sviniarski Systems',
      en: 'Verification code – Sviniarski Systems',
      de: 'Bestätigungscode – Sviniarski Systems',
      uk: 'Код підтвердження – Sviniarski Systems',
    },
    code: '{{ .Token }}',
    preheader: {
      pl: 'Twój jednorazowy kod weryfikacyjny.',
      en: 'Your one-time verification code.',
      de: 'Ihr einmaliger Bestätigungscode.',
      uk: 'Ваш одноразовий код підтвердження.',
    },
    title: { pl: 'Kod weryfikacyjny', en: 'Verification code', de: 'Bestätigungscode', uk: 'Код підтвердження' },
    body: {
      pl: 'Wpisz ten kod w aplikacji, aby potwierdzić operację:',
      en: 'Enter this code in the app to confirm the action:',
      de: 'Geben Sie diesen Code in der App ein, um den Vorgang zu bestätigen:',
      uk: 'Введіть цей код у застосунку, щоб підтвердити дію:',
    },
    note: {
      pl: 'Nikomu nie podawaj tego kodu. Jeśli to nie Ty, zmień hasło.',
      en: 'Never share this code. If this was not you, change your password.',
      de: 'Geben Sie diesen Code niemals weiter. Wenn Sie das nicht waren, ändern Sie Ihr Passwort.',
      uk: 'Нікому не повідомляйте цей код. Якщо це були не ви, змініть пароль.',
    },
  },
};

// ───────────────────────── Układ ─────────────────────────

const esc = (s) => s; // teksty są nasze; zmienne Supabase są już escapowane przez Go templates

function layout({ lang, preheader, title, body, button, url, code, note, fallback, footer, logo, companyLogo }) {
  const buttonHtml = url
    ? `
              <table role="presentation" cellpadding="0" cellspacing="0" border="0" align="center" style="margin:28px auto 0;">
                <tr>
                  <td align="center" bgcolor="${C.button}" style="border-radius:12px;">
                    <a href="${url}" target="_blank" style="display:inline-block;padding:15px 34px;font-family:Arial,Helvetica,sans-serif;font-size:16px;font-weight:bold;line-height:20px;color:#FFFFFF;text-decoration:none;border-radius:12px;">${button}</a>
                  </td>
                </tr>
              </table>
              <p style="margin:28px 0 6px;font-family:Arial,Helvetica,sans-serif;font-size:12px;line-height:18px;color:${C.muted};text-align:center;">${fallback}</p>
              <p style="margin:0;font-family:Arial,Helvetica,sans-serif;font-size:12px;line-height:18px;text-align:center;word-break:break-all;"><a href="${url}" target="_blank" style="color:${C.button};text-decoration:underline;">${url}</a></p>`
    : '';
  const codeHtml = code
    ? `
              <table role="presentation" cellpadding="0" cellspacing="0" border="0" align="center" style="margin:24px auto 0;">
                <tr>
                  <td align="center" style="background:${C.bg};border:1px solid ${C.border};border-radius:14px;padding:16px 28px;font-family:'Courier New',Courier,monospace;font-size:32px;font-weight:bold;letter-spacing:8px;color:${C.navy};">${code}</td>
                </tr>
              </table>`
    : '';

  return `<!DOCTYPE html>
<html lang="${lang}" xmlns="http://www.w3.org/1999/xhtml">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta http-equiv="X-UA-Compatible" content="IE=edge">
  <meta name="color-scheme" content="light">
  <meta name="supported-color-schemes" content="light">
  <title>Sviniarski Systems</title>
  <style>
    @media only screen and (max-width: 620px) {
      .card-pad { padding-left: 24px !important; padding-right: 24px !important; }
      .title { font-size: 24px !important; line-height: 30px !important; }
    }
  </style>
</head>
<body style="margin:0;padding:0;background:${C.bg};-webkit-text-size-adjust:100%;">
  <div style="display:none;max-height:0;overflow:hidden;opacity:0;mso-hide:all;">${preheader}&#8203;&nbsp;&#8203;&nbsp;&#8203;&nbsp;</div>
  <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" bgcolor="${C.bg}" style="background:${C.bg};">
    <tr>
      <td align="center" style="padding:36px 12px;">
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="max-width:560px;background:${C.card};border:1px solid ${C.border};border-radius:20px;">
          <tr>
            <td align="center" style="padding:40px 32px 8px;">
              <img src="${logo}" width="170" alt="Sviniarski Systems" style="display:block;margin:0 auto;width:170px;max-width:170px;height:auto;border:0;outline:none;text-decoration:none;">
            </td>
          </tr>
          <tr>
            <td align="center" style="padding:16px 0 0;">
              <table role="presentation" cellpadding="0" cellspacing="0" border="0"><tr><td width="56" height="3" bgcolor="${C.copper}" style="font-size:0;line-height:0;border-radius:2px;">&nbsp;</td></tr></table>
            </td>
          </tr>
          <tr>
            <td class="card-pad" style="padding:24px 44px 40px;">
              <h1 class="title" style="margin:0 0 14px;font-family:Georgia,'Times New Roman',serif;font-size:28px;line-height:34px;font-weight:bold;color:${C.navy};text-align:center;">${title}</h1>
              <p style="margin:0;font-family:Arial,Helvetica,sans-serif;font-size:16px;line-height:25px;color:${C.text};text-align:center;">${body}</p>${codeHtml}${buttonHtml}
              <p style="margin:28px 0 0;padding-top:20px;border-top:1px solid ${C.border};font-family:Arial,Helvetica,sans-serif;font-size:13px;line-height:20px;color:${C.muted};text-align:center;">${note}</p>
            </td>
          </tr>
          <tr>
            <td align="center" style="padding:0 32px 32px;">
              <img src="${companyLogo}" width="120" alt="Sviniarski &amp; Co." style="display:block;margin:0 auto;width:120px;max-width:120px;height:auto;border:0;outline:none;text-decoration:none;">
            </td>
          </tr>
        </table>
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="max-width:560px;">
          <tr>
            <td align="center" style="padding:24px 16px 0;">
              <p style="margin:0;font-family:Arial,Helvetica,sans-serif;font-size:12px;line-height:18px;color:${C.muted};">Sviniarski Systems · © ${new Date().getFullYear()} Sviniarski &amp; Co.<br>${footer}</p>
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

/** Tekst zależny od języka jako warunek Go template (Supabase). */
function choose(texts) {
  const [first, ...rest] = LANGS.filter((l) => l !== 'pl');
  let out = `{{ if eq $lang "${first}" }}${texts[first]}`;
  for (const l of rest) out += `{{ else if eq $lang "${l}" }}${texts[l]}`;
  return `${out}{{ else }}${texts.pl}{{ end }}`;
}

function build(msg, { lang, sample, logo, companyLogo }) {
  const pick = (t) => (t ? (lang ? t[lang] : choose(t)) : undefined);
  let html = layout({
    lang: lang ?? '{{ if eq $lang "en" }}en{{ else if eq $lang "de" }}de{{ else if eq $lang "uk" }}uk{{ else }}pl{{ end }}',
    preheader: pick(msg.preheader),
    title: pick(msg.title),
    body: pick(msg.body),
    button: pick(msg.button),
    url: msg.url,
    code: msg.code,
    note: pick(msg.note),
    fallback: pick(common.fallback),
    footer: pick(common.footer),
    logo,
    companyLogo,
  });
  if (sample) {
    for (const [k, v] of Object.entries(sample)) html = html.replaceAll(k, v);
    return html;
  }
  // printf "%v" — bezpieczne także gdy użytkownik nie ma locale w metadanych.
  return `{{ $lang := printf "%v" .Data.locale }}` + html;
}

const previewIdx = process.argv.indexOf('--preview');
if (previewIdx > 0) {
  const out = process.argv[previewIdx + 1];
  mkdirSync(out, { recursive: true });
  copyFileSync(join(here, 'assets', 'logo-email.png'), join(out, 'logo-email.png'));
  copyFileSync(join(here, 'assets', 'company-email.png'), join(out, 'company-email.png'));
  const sample = {
    '{{ .ConfirmationURL }}': 'https://juiaujfgmgpwuxspwugk.supabase.co/auth/v1/verify?token=przyklad&type=signup&redirect_to=http://localhost:5173',
    '{{ .Token }}': '482913',
    '{{ .Email }}': 'jan@example.com',
    '{{ .NewEmail }}': 'jan.nowy@example.com',
  };
  const links = [];
  for (const [name, msg] of Object.entries(messages)) {
    for (const lang of LANGS) {
      const file = `${name}.${lang}.html`;
      writeFileSync(join(out, file), build(msg, { lang, sample, logo: 'logo-email.png', companyLogo: 'company-email.png' }));
      links.push(`<li><a href="${file}">${name} (${lang})</a></li>`);
    }
  }
  writeFileSync(join(out, 'index.html'), `<!doctype html><meta charset="utf-8"><title>Podgląd maili</title><ul style="font-family:sans-serif;line-height:1.8">${links.join('')}</ul>`);
  console.log(`podgląd: ${out}`);
} else {
  const subjects = [];
  for (const [name, msg] of Object.entries(messages)) {
    writeFileSync(join(here, `${name}.html`), build(msg, { logo: LOGO_URL, companyLogo: COMPANY_LOGO_URL }));
    // Temat też wybiera język konta (Go template w polu „Subject” w Supabase).
    subjects.push(`${name}:\n{{ $lang := printf "%v" .Data.locale }}${choose(msg.subject)}\n`);
  }
  writeFileSync(join(here, 'subjects.txt'), subjects.join('\n'));
  console.log('wygenerowano:', Object.keys(messages).map((n) => `${n}.html`).join(', '));
}
