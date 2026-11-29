// Wstawia dane strukturalne schema.org (JSON-LD, źródło: sites/structured-data.mjs)
// do każdej strony HTML firmy, dokumentów i aplikacji web. Nowe strony
// w sites/sviniarskico.com i sites/docs.sviniarskico.com dostają je same.
//   node sites/build-structured-data.mjs          # zapisuje pliki
//   node sites/build-structured-data.mjs --check  # błąd, gdy pliki są nieaktualne
// CI uruchamia go przed każdym wdrożeniem stron i aplikacji.
import { readFileSync, writeFileSync, readdirSync } from 'node:fs';
import { dirname, join, relative, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import { applyStructuredData, isNoindex, APP_URL } from './structured-data.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');

function htmlFiles(dir) {
  return readdirSync(dir, { withFileTypes: true, recursive: true })
    .filter((e) => e.isFile() && e.name.endsWith('.html'))
    .map((e) => join(e.parentPath, e.name));
}

// Adres strony z jej ścieżki (Cloudflare podaje /systems dla systems.html).
const urlFor = (host, dir, file) => {
  const path = relative(dir, file).split(sep).join('/')
    .replace(/(^|\/)index\.html$/, '$1').replace(/\.html$/, '');
  return `https://${host}/${path}`;
};

const pages = [];
for (const host of ['sviniarskico.com', 'docs.sviniarskico.com']) {
  const dir = join(root, 'sites', host);
  for (const file of htmlFiles(dir)) pages.push({ file, url: urlFor(host, dir, file) });
}
// Aplikacja web (Flutter kopiuje web/index.html do builda). live.html to
// podgląd kamery dla zalogowanych — nie jest stroną dla wyszukiwarek.
pages.push({ file: join(root, 'apps/client/web/index.html'), url: APP_URL });

const check = process.argv.includes('--check');
const stale = [];
for (const { file, url } of pages) {
  const html = readFileSync(file, 'utf8');
  if (isNoindex(html)) continue;
  const out = applyStructuredData(html, url);
  if (out === html) continue;
  const name = relative(root, file);
  if (check) stale.push(name);
  else { writeFileSync(file, out); console.log(`Zapisano ${name}`); }
}
if (check) {
  if (stale.length) {
    console.error(`Nieaktualne dane strukturalne – uruchom: node sites/build-structured-data.mjs\n  ${stale.join('\n  ')}`);
    process.exit(1);
  }
  console.log('Dane strukturalne aktualne.');
}
