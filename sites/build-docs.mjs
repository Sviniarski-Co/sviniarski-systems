// Generuje dokumenty aplikacji dla docs.sviniarskico.com z ich źródeł w repo,
// żeby treść w aplikacji i na stronie była zawsze ta sama.
//   node sites/build-docs.mjs          # zapisuje pliki
//   node sites/build-docs.mjs --check  # błąd, gdy pliki w repo są nieaktualne
// CI uruchamia go przed każdym wdrożeniem docs (potem build-structured-data.mjs).
//
// Teraz: Regulamin Sviniarski Systems (apps/client/lib/features/legal/terms_content.dart)
//        → sites/docs.sviniarskico.com/systems/terms.html
import { readFileSync, writeFileSync, existsSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { applyStructuredData } from './structured-data.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const termsSrc = join(root, 'apps/client/lib/features/legal/terms_content.dart');
const termsOut = join(root, 'sites/docs.sviniarskico.com/systems/terms.html');

// ── Minimalny parser stałych tekstowych Darta ──────────────────────────────
// Obsługuje to, czego używa terms_content.dart: literały '…' i "…",
// sklejanie sąsiednich literałów, $nazwa / ${nazwa} oraz wywołania
// LegalDocument(...) / LegalSection('…', [ … ]).

function tokenize(src) {
  const out = [];
  let i = 0;
  while (i < src.length) {
    const c = src[i];
    if (/\s/.test(c)) { i++; continue; }
    if (src.startsWith('//', i)) { i = src.indexOf('\n', i); if (i < 0) break; continue; }
    if (src.startsWith('/*', i)) { i = src.indexOf('*/', i) + 2; continue; }
    if (c === "'" || c === '"') {
      if (src.startsWith(c.repeat(3), i)) throw new Error('Wielolinijkowe literały nie są obsługiwane');
      let j = i + 1, parts = [], buf = '';
      while (src[j] !== c) {
        if (j >= src.length || src[j] === '\n') throw new Error(`Niedomknięty literał w znaku ${i}`);
        if (src[j] === '\\') {
          const e = src[j + 1];
          buf += { n: '\n', t: '\t', '\\': '\\', "'": "'", '"': '"', $: '$' }[e] ?? e;
          j += 2;
        } else if (src[j] === '$') {
          if (buf) parts.push(buf), buf = '';
          let m;
          if (src[j + 1] === '{') {
            const end = src.indexOf('}', j);
            m = src.slice(j + 2, end).trim(); j = end + 1;
          } else {
            m = /^[A-Za-z_]\w*/.exec(src.slice(j + 1))[0]; j += 1 + m.length;
          }
          parts.push({ ref: m });
        } else buf += src[j++];
      }
      if (buf) parts.push(buf);
      out.push({ t: 'str', parts });
      i = j + 1;
      continue;
    }
    const id = /^[A-Za-z_]\w*/.exec(src.slice(i));
    if (id) { out.push({ t: 'id', v: id[0] }); i += id[0].length; continue; }
    out.push({ t: 'p', v: c }); i++;
  }
  return out;
}

function parseDart(src) {
  const toks = tokenize(src);
  const consts = {};
  let k = 0;
  const peek = () => toks[k];
  const eat = (v) => {
    const tk = toks[k++];
    if (v !== undefined && tk?.v !== v) throw new Error(`Oczekiwano „${v}”, jest ${JSON.stringify(tk)}`);
    return tk;
  };
  const text = (parts) => parts.map(p => {
    if (typeof p === 'string') return p;
    if (!(p.ref in consts)) throw new Error(`Nieznana stała $${p.ref}`);
    return consts[p.ref];
  }).join('');

  function expr() {
    const tk = peek();
    if (tk.t === 'str') {
      let s = '';
      while (peek()?.t === 'str') s += text(eat().parts);
      return s;
    }
    if (tk.v === '[') {
      eat('['); const items = [];
      while (peek().v !== ']') { items.push(expr()); if (peek().v === ',') eat(','); }
      eat(']'); return items;
    }
    if (tk.t === 'id' && toks[k + 1]?.v === '(') {
      const name = eat().v; eat('(');
      const pos = [], named = {};
      while (peek().v !== ')') {
        if (peek().t === 'id' && toks[k + 1]?.v === ':') { const n = eat().v; eat(':'); named[n] = expr(); }
        else pos.push(expr());
        if (peek().v === ',') eat(',');
      }
      eat(')');
      if (name === 'LegalSection') return { title: pos[0], paragraphs: pos[1] };
      if (name === 'LegalDocument') return named;
      throw new Error(`Nieobsługiwane wywołanie ${name}`);
    }
    if (tk.t === 'id' && tk.v in consts) return consts[eat().v];
    throw new Error(`Nieobsługiwane wyrażenie ${JSON.stringify(tk)}`);
  }

  while (k < toks.length) {
    if (peek().v === 'const' && toks[k + 1]?.t === 'id' && toks[k + 2]?.v === '=') {
      eat(); const name = eat().v; eat('=');
      consts[name] = expr();
      eat(';');
    } else k++;
  }
  return consts;
}

// ── HTML ──────────────────────────────────────────────────────────────────
const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
// Adresy e-mail i https:// w treści stają się linkami.
const linkify = (s) => esc(s)
  .replace(/https:\/\/[^\s<]+?(?=[.,;:)]?(\s|$))/g, (u) => `<a href="${u}">${u}</a>`)
  .replace(/\b[\w.+-]+@[\w-]+\.[\w.]+\w/g, (m) => `<a href="mailto:${m}">${m}</a>`);

function article(doc, lang) {
  const id = (i) => `${lang}-s${i + 1}`;
  return `      <article data-lang-block="${lang}" lang="${lang}">
        <span class="eyebrow">Sviniarski Systems</span>
        <h1>${esc(doc.title)}</h1>
        <p class="updated">${esc(doc.effectiveLabel)}</p>

        <nav class="toc" aria-label="${lang === 'pl' ? 'Spis treści' : 'Contents'}">
          <b>${lang === 'pl' ? 'Spis treści' : 'Contents'}</b>
          <ol>
${doc.sections.map((s, i) => `            <li><a href="#${id(i)}">${esc(s.title.replace(/^(§?\d+\.)\s*/, ''))}</a></li>`).join('\n')}
          </ol>
        </nav>

        <p>${linkify(doc.intro)}</p>
${doc.sections.map((s, i) => `
        <h2 id="${id(i)}">${esc(s.title)}</h2>
        <ol class="clauses">
${s.paragraphs.map(p => `          <li>${linkify(p)}</li>`).join('\n')}
        </ol>`).join('\n')}
      </article>`;
}

function termsHtml(c) {
  return `<!doctype html>
<!-- Plik generowany: node sites/build-docs.mjs (źródło: apps/client/lib/features/legal/terms_content.dart). Nie edytuj ręcznie. -->
<html lang="pl">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Regulamin Sviniarski Systems – Dokumenty Sviniarski &amp; Co.</title>
  <meta name="description" content="${esc(c.termsPl.title)}. Obowiązuje od ${c.termsVersionDate}.">
  <meta name="theme-color" content="#0F2240">
  <link rel="canonical" href="https://docs.sviniarskico.com/systems/terms">
  <link rel="icon" type="image/png" href="/assets/favicon.png">
  <link rel="apple-touch-icon" href="/assets/apple-touch-icon.png">
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Source+Serif+4:opsz,wght@8..60,600;8..60,700&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="/assets/site.css">
  <link rel="stylesheet" href="/assets/docs.css">
</head>
<body>
<!--#header-start-->
  <!--#header-end-->

  <main class="doc">
    <div class="wrap">
      <p class="crumbs"><a href="/" data-i18n="crumbHome">Dokumenty</a> <span aria-hidden="true">›</span> Sviniarski Systems</p>

${article(c.termsPl, 'pl')}

${article(c.termsEn, 'en')}
    </div>
  </main>

<!--#footer-start-->
  <!--#footer-end-->

  <script>
    window.I18N = {
      /*#i18n-start*/
      /*#i18n-end*/
      crumbHome: 'Documents',
    };
    window.META_EN = '${esc(c.termsEn.title)}. Effective ${c.termsVersionDate}.';
  </script>
  <script src="/assets/site.js"></script>
</body>
</html>
`;
}

// Nagłówek, stopka i wspólne tłumaczenia są w index.html między znacznikami
// <!--#header-start--> … <!--#header-end-->, <!--#footer-…-->, /*#i18n-…*/.
// Każda inna strona docs ma te same znaczniki – skrypt podmienia ich treść.
const MARK = (name, side) => new RegExp(`(<!--|/\\*)#${name}-${side}(-->|\\*/)`);
const BLOCKS = ['header', 'footer', 'i18n'];
function block(html, name) {
  const a = MARK(name, 'start').exec(html), b = MARK(name, 'end').exec(html);
  if (!a || !b) return null;
  return { from: a.index + a[0].length, to: b.index };
}
function syncBlocks(html, index, file) {
  for (const name of BLOCKS) {
    const src = block(index, name), dst = block(html, name);
    if (!dst) throw new Error(`${file}: brak bloku ${name}`);
    html = html.slice(0, dst.from) + index.slice(src.from, src.to) + html.slice(dst.to);
  }
  return html;
}

const docsDir = join(root, 'sites/docs.sviniarskico.com');
const siteAssets = join(root, 'sites/sviniarskico.com/assets');
// Te same pliki co na stronie firmy (jedno źródło: sites/sviniarskico.com/assets).
const SHARED_ASSETS = ['site.css', 'site.js', 'favicon.png', 'apple-touch-icon.png', 'systems-logo.webp'];

const index = readFileSync(join(docsDir, 'index.html'), 'utf8');
const consts = parseDart(readFileSync(termsSrc, 'utf8'));
// Dane strukturalne (JSON-LD) wstawia ten sam kod co build-structured-data.mjs.
const terms = applyStructuredData(syncBlocks(termsHtml(consts), index, 'terms'), 'https://docs.sviniarskico.com/systems/terms');
const outputs = new Map([[termsOut, terms]]);
for (const f of ['privacy.html']) {
  const p = join(docsDir, f);
  outputs.set(p, syncBlocks(readFileSync(p, 'utf8'), index, f));
}
for (const a of SHARED_ASSETS) outputs.set(join(docsDir, 'assets', a), readFileSync(join(siteAssets, a)));

const same = (p, data) => existsSync(p) && Buffer.compare(readFileSync(p), Buffer.from(data)) === 0;
if (process.argv.includes('--check')) {
  const stale = [...outputs].filter(([p, d]) => !same(p, d)).map(([p]) => p.slice(root.length + 1));
  if (stale.length) {
    console.error(`Nieaktualne pliki docs – uruchom: node sites/build-docs.mjs\n  ${stale.join('\n  ')}`);
    process.exit(1);
  }
  console.log('Dokumenty aktualne.');
} else {
  mkdirSync(dirname(termsOut), { recursive: true });
  for (const [p, d] of outputs) if (!same(p, d)) { writeFileSync(p, d); console.log(`Zapisano ${p.slice(root.length + 1)}`); }
}
