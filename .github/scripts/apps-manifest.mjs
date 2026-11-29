// Aktualizuje latest.json — listę najnowszych instalatorów, którą czytają
// aplikacje (powiadomienie o aktualizacji) i strona z instalkami.
//
//   node apps-manifest.mjs <stary latest.json|-> <nowy latest.json> <baseUrl> <wersja> <build> <platforma=plik>...
//
// baseUrl to adres katalogu z plikami tej wersji (np. .../releases/download/<tag>).
// Platformy, których w tym przebiegu nie opublikowano, zostają ze starego
// pliku bez zmian.
import { existsSync, readFileSync, writeFileSync } from 'node:fs';

const [oldPath, outPath, baseUrl, version, buildStr, ...pairs] = process.argv.slice(2);
const build = Number(buildStr);
if (!outPath || !baseUrl || !version || !Number.isInteger(build) || pairs.length === 0) {
  console.error('Użycie: apps-manifest.mjs <stary|-> <nowy> <baseUrl> <wersja> <build> <platforma=plik>...');
  process.exit(1);
}

let manifest = {};
if (oldPath !== '-' && existsSync(oldPath)) {
  try {
    manifest = JSON.parse(readFileSync(oldPath, 'utf8'));
  } catch {
    console.warn('Stary latest.json nieczytelny — zaczynam od nowa.');
  }
}

const platforms = typeof manifest.platforms === 'object' && manifest.platforms ? manifest.platforms : {};
const published = new Date().toISOString();
for (const pair of pairs) {
  const [platform, file] = pair.split('=');
  platforms[platform] = {
    ...platforms[platform],
    version,
    build,
    published,
    file,
    url: `${baseUrl.replace(/\/$/, '')}/${file}`,
  };
}

writeFileSync(outPath, JSON.stringify({ name: 'Sviniarski Systems', updated: published, platforms }, null, 2) + '\n');
console.log(readFileSync(outPath, 'utf8'));
