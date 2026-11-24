// Wspólny skrypt strony: język (PL/EN) i ustawienia dostępności.
(() => {
  const t = { en: window.I18N || {} };
  // Polskie teksty są w HTML – zapamiętujemy je jako wersję „pl”.
  t.pl = {};
  document.querySelectorAll('[data-i18n]').forEach(el => t.pl[el.dataset.i18n] = el.textContent);
  document.querySelectorAll('[data-i18n-html]').forEach(el => t.pl[el.dataset.i18nHtml] = el.innerHTML);
  const meta = {
    pl: document.querySelector('meta[name=description]').content,
    en: window.META_EN || '',
  };

  function setLang(lang) {
    const d = t[lang];
    document.documentElement.lang = lang;
    document.querySelectorAll('[data-i18n]').forEach(el => { if (d[el.dataset.i18n]) el.textContent = d[el.dataset.i18n]; });
    document.querySelectorAll('[data-i18n-html]').forEach(el => { if (d[el.dataset.i18nHtml]) el.innerHTML = d[el.dataset.i18nHtml]; });
    if (meta[lang]) document.querySelector('meta[name=description]').content = meta[lang];
    document.querySelectorAll('[data-lang-block]').forEach(el => { el.hidden = el.dataset.langBlock !== lang; });
    document.querySelectorAll('.lang button').forEach(b => b.setAttribute('aria-pressed', String(b.dataset.lang === lang)));
    try { localStorage.setItem('lang', lang); } catch (_) {}
  }

  let saved = null;
  try { saved = localStorage.getItem('lang'); } catch (_) {}
  const initial = saved || ((navigator.language || 'pl').toLowerCase().startsWith('pl') ? 'pl' : 'en');
  setLang(initial);
  document.querySelectorAll('.lang button').forEach(b => b.addEventListener('click', () => setLang(b.dataset.lang)));
  document.getElementById('year').textContent = new Date().getFullYear();

  // Dostępność – te same opcje co w aplikacji, zapamiętane w przeglądarce.
  const root = document.documentElement;
  const defaults = { scale: 1, hc: false, ul: false, rm: matchMedia('(prefers-reduced-motion: reduce)').matches };
  let a11y = { ...defaults };
  try { Object.assign(a11y, JSON.parse(localStorage.getItem('a11y') || '{}')); } catch (_) {}
  function applyA11y() {
    root.style.setProperty('--scale', a11y.scale);
    for (const k of ['hc', 'ul', 'rm']) root.classList.toggle(k, !!a11y[k]);
    document.querySelectorAll('[data-scale]').forEach(b =>
      b.setAttribute('aria-pressed', String(Number(b.dataset.scale) === Number(a11y.scale))));
    document.querySelectorAll('[data-opt]').forEach(i => i.checked = !!a11y[i.dataset.opt]);
    document.querySelector('meta[name=theme-color]').content = a11y.hc ? '#000000' : '#0F2240';
    try { localStorage.setItem('a11y', JSON.stringify(a11y)); } catch (_) {}
  }
  applyA11y();
  document.querySelectorAll('[data-scale]').forEach(b =>
    b.addEventListener('click', () => { a11y.scale = Number(b.dataset.scale); applyA11y(); }));
  document.querySelectorAll('[data-opt]').forEach(i =>
    i.addEventListener('change', () => { a11y[i.dataset.opt] = i.checked; applyA11y(); }));
  document.getElementById('a11y-reset').addEventListener('click', () => { a11y = { ...defaults }; applyA11y(); });

  const a11yBtn = document.getElementById('a11y-btn');
  const panel = document.getElementById('a11y-panel');
  function togglePanel(open) {
    panel.hidden = !open;
    a11yBtn.setAttribute('aria-expanded', String(open));
    if (open) panel.querySelector('button, input').focus();
  }
  a11yBtn.addEventListener('click', () => togglePanel(panel.hidden));
  document.addEventListener('keydown', e => {
    if (e.key === 'Escape' && !panel.hidden) { togglePanel(false); a11yBtn.focus(); }
  });
  document.addEventListener('click', e => {
    if (!panel.hidden && !panel.contains(e.target) && !a11yBtn.contains(e.target)) togglePanel(false);
  });})();
