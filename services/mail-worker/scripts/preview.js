// Podgląd powiadomienia: node scripts/preview.js <katalog>
import { copyFileSync, mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { notificationSubject, renderNotificationHtml } from '../src/message.js';

const here = dirname(fileURLToPath(import.meta.url));
const out = process.argv[2] ?? join(here, '..', 'preview');
mkdirSync(out, { recursive: true });
copyFileSync(join(here, '..', '..', '..', 'supabase', 'templates', 'assets', 'company-email.png'), join(out, 'company-email.png'));

const sample = {
  fromName: 'Jan Kowalski',
  fromAddress: 'jan.kowalski@example.pl',
  subject: 'Pytanie o aplikację Sviniarski Systems',
  date: '2026-11-24T14:30:00Z',
  text: 'Dzień dobry,\n\nczy aplikacja obsługuje bramę wjazdową i licznik energii z Supli? Mam też gniazdka Sonoff na eWeLink.\n\nPozdrawiam,\nJan',
  attachments: [{ filename: 'zdjecie-bramy.jpg', size: 1_843_200 }],
};
writeFileSync(join(out, 'index.html'), renderNotificationHtml(sample, { logo: 'company-email.png' }));
console.log(`${notificationSubject(sample.subject, sample.fromName, sample.fromAddress)} → ${join(out, 'index.html')}`);
