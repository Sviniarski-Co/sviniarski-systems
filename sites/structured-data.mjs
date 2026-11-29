// Dane strukturalne schema.org (JSON-LD) dla wszystkich stron Sviniarski & Co.
// Jedno źródło: dane firmy i aplikacji są tutaj, a skrypt
// sites/build-structured-data.mjs wstawia je do każdej strony
// (sviniarskico.com, docs.sviniarskico.com, aplikacja systems.sviniarskico.com).
//
// Nie dopisuj danych, których firma nie podaje publicznie (adres, telefon,
// NIP) — wyszukiwarki traktują je jako oficjalne.
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');

export const COMPANY_URL = 'https://sviniarskico.com/';
export const APP_URL = 'https://systems.sviniarskico.com/';
const REPO_URL = 'https://github.com/Sviniarski-Co/sviniarski-systems';
const EMAIL = 'kontakt@sviniarskico.com';

const ORG_ID = `${COMPANY_URL}#organization`;
const APP_ID = `${APP_URL}#app`;

const organization = {
  '@type': 'Organization',
  '@id': ORG_ID,
  name: 'Sviniarski & Co.',
  url: COMPANY_URL,
  logo: {
    '@type': 'ImageObject',
    url: `${COMPANY_URL}assets/company-logo.webp`,
    width: 880,
    height: 588,
  },
  image: `${COMPANY_URL}assets/company-logo.webp`,
  description: 'Software house tworzący wieloplatformowe aplikacje. Twórcy Sviniarski Systems, jednej aplikacji do całego inteligentnego domu.',
  email: EMAIL,
  contactPoint: {
    '@type': 'ContactPoint',
    contactType: 'customer support',
    email: EMAIL,
    availableLanguage: ['pl', 'en'],
  },
  sameAs: ['https://github.com/Sviniarski-Co'],
};

// Wersja aplikacji z pubspec.yaml (tak samo jak w workflow Apps).
const appVersion = /^version:\s*([0-9][0-9.]*)/m.exec(
  readFileSync(join(root, 'apps/client/pubspec.yaml'), 'utf8'),
)?.[1];

const application = {
  '@type': 'SoftwareApplication',
  '@id': APP_ID,
  name: 'Sviniarski Systems',
  url: APP_URL,
  description: 'Jedna aplikacja do całego inteligentnego domu: urządzenia Supla i eWeLink w jednym miejscu, bez reklam. Pokoje, sceny i asystent AI działają ponad markami.',
  applicationCategory: 'UtilitiesApplication',
  applicationSubCategory: 'Inteligentny dom',
  operatingSystem: 'Web, Windows, macOS, Android',
  ...(appVersion && { softwareVersion: appVersion }),
  image: `${COMPANY_URL}assets/systems-logo.webp`,
  downloadUrl: `${REPO_URL}/releases/latest`,
  installUrl: APP_URL,
  inLanguage: ['pl', 'en'],
  author: { '@id': ORG_ID },
  publisher: { '@id': ORG_ID },
  termsOfService: 'https://docs.sviniarskico.com/systems/terms',
  sameAs: [REPO_URL],
};

// Każda domena ma swój WebSite; wydawcą jest zawsze firma.
const SITES = {
  'sviniarskico.com': { name: 'Sviniarski & Co.' },
  'docs.sviniarskico.com': { name: 'Dokumenty Sviniarski & Co.', alternateName: 'Sviniarski & Co. Documents' },
  'systems.sviniarskico.com': { name: 'Sviniarski Systems', about: { '@id': APP_ID } },
};

// Strony, które opisują aplikację, dostają cały obiekt SoftwareApplication;
// pozostałe odwołują się do niego tylko przez @id (gdy go dotyczą).
const APP_PAGES = new Set(['https://sviniarskico.com/systems', APP_URL]);
const ABOUT_APP = new Set(['https://docs.sviniarskico.com/systems/terms']);

/** Graf JSON-LD dla strony o adresie `url`. */
export function structuredData({ url, title, description }) {
  const host = new URL(url).host;
  const site = SITES[host];
  if (!site) throw new Error(`Nieznana domena ${host} – dopisz ją w SITES`);
  const siteUrl = `https://${host}/`;
  const websiteId = `${siteUrl}#website`;

  const graph = [
    organization,
    {
      '@type': 'WebSite',
      '@id': websiteId,
      url: siteUrl,
      ...site,
      inLanguage: ['pl', 'en'],
      publisher: { '@id': ORG_ID },
    },
    {
      '@type': 'WebPage',
      '@id': `${url}#webpage`,
      url,
      name: title,
      ...(description && { description }),
      inLanguage: 'pl',
      isPartOf: { '@id': websiteId },
      publisher: { '@id': ORG_ID },
      ...(APP_PAGES.has(url) || ABOUT_APP.has(url) ? { about: { '@id': APP_ID } } : {}),
    },
  ];
  if (APP_PAGES.has(url)) graph.push(application);
  return { '@context': 'https://schema.org', '@graph': graph };
}

// ── Wstawianie do HTML ────────────────────────────────────────────────────
const START = '<!--#ld-start-->';
const END = '<!--#ld-end-->';

const decode = (s) => s
  .replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"')
  .replace(/&#39;/g, "'").replace(/&amp;/g, '&');
const meta = (html, re) => { const m = re.exec(html); return m ? decode(m[1].trim()) : undefined; };

/** Czy strona ma być pominięta (np. 404 z noindex). */
export const isNoindex = (html) => /<meta\s+name="robots"\s+content="[^"]*noindex/i.test(html);

/**
 * Zwraca `html` z aktualnym blokiem JSON-LD przed </head>.
 * `url` — adres strony; gdy strona ma <link rel="canonical">, wygrywa canonical.
 */
export function applyStructuredData(html, url) {
  url = meta(html, /<link\s+rel="canonical"\s+href="([^"]+)"/i) ?? url;
  const data = structuredData({
    url,
    title: meta(html, /<title>([^<]*)<\/title>/i),
    description: meta(html, /<meta\s+name="description"\s+content="([^"]*)"/i),
  });
  // „<” jako <, żeby treść nigdy nie zamknęła znacznika <script>.
  const json = JSON.stringify(data, null, 2).replace(/</g, '\\u003c').replace(/\n/g, '\n  ');
  const block = `${START}\n  <script type="application/ld+json">\n  ${json}\n  </script>\n  ${END}`;

  const a = html.indexOf(START), b = html.indexOf(END);
  if (a >= 0 && b > a) return html.slice(0, a) + block + html.slice(b + END.length);
  const head = html.search(/<\/head>/i);
  if (head < 0) throw new Error(`${url}: brak </head>`);
  return `${html.slice(0, head)}  ${block}\n${html.slice(head)}`;
}
