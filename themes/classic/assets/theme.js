// Classic: the menu panel, header search, sticky header, back-to-top and "Load more". The site works without it.
(() => {
  'use strict';
  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;

  // ---------------------------------------------------------------- the menu panel (fullscreen or side)
  const panel = $('[data-menu-panel]');
  const openers = $$('[data-menu-open]');
  let lastFocus = null;
  function openMenu() {
    if (!panel) return;
    lastFocus = document.activeElement;
    panel.hidden = false;
    document.body.classList.add('menu-is-open');
    openers.forEach(b => b.setAttribute('aria-expanded', 'true'));
    requestAnimationFrame(() => requestAnimationFrame(() => panel.classList.add('is-open')));
    setTimeout(() => ($('nav a', panel) || $('.menu-close', panel))?.focus(), 60);
  }
  function closeMenu() {
    if (!panel || panel.hidden) return;
    panel.classList.remove('is-open');
    document.body.classList.remove('menu-is-open');
    openers.forEach(b => b.setAttribute('aria-expanded', 'false'));
    setTimeout(() => { panel.hidden = true; }, reduced ? 0 : 400);
    lastFocus?.focus?.();
  }
  openers.forEach(b => b.addEventListener('click', openMenu));
  $$('[data-menu-close]', panel || document).forEach(b => b.addEventListener('click', closeMenu));
  panel?.addEventListener('click', e => { if (e.target.closest('a[href^="#"]')) closeMenu(); });
  // Keep the keyboard inside the open panel.
  panel?.addEventListener('keydown', e => {
    if (e.key !== 'Tab') return;
    const items = $$('a[href], button:not([disabled])', $('.menu-panel-inner', panel)).filter(n => n.offsetParent !== null);
    if (!items.length) return;
    const first = items[0];
    const last = items[items.length - 1];
    if (e.shiftKey && document.activeElement === first) { e.preventDefault(); last.focus(); }
    else if (!e.shiftKey && document.activeElement === last) { e.preventDefault(); first.focus(); }
  });

  // ---------------------------------------------------------------- header search
  const searchToggle = $('[data-search-toggle]');
  const searchBox = $('#header-search');
  searchToggle?.addEventListener('click', () => {
    const open = searchBox.hidden;
    searchBox.hidden = !open;
    searchToggle.setAttribute('aria-expanded', String(open));
    if (open) $('input', searchBox)?.focus();
  });

  document.addEventListener('keydown', e => {
    if (e.key !== 'Escape') return;
    if (panel && !panel.hidden) closeMenu();
    else if (searchBox && !searchBox.hidden) { searchBox.hidden = true; searchToggle.setAttribute('aria-expanded', 'false'); searchToggle.focus(); }
  });

  // ---------------------------------------------------------------- scrolling: header shadow, back to top
  const header = $('[data-header]');
  const backToTop = $('[data-back-to-top]');
  let ticking = false;
  const onScroll = () => {
    ticking = false;
    const y = window.scrollY;
    header?.classList.toggle('is-scrolled', y > (header.classList.contains('is-over') ? 160 : 10));
    backToTop?.classList.toggle('is-visible', y > window.innerHeight * .8);
  };
  window.addEventListener('scroll', () => { if (!ticking) { ticking = true; requestAnimationFrame(onScroll); } }, { passive: true });
  onScroll();

  // ---------------------------------------------------------------- the menu on one line
  // The logo fills the header's height. When logo and menu don't both fit, the logo gets smaller (down to about 40px);
  // when even that isn't enough, the menu button takes the menu's place. Never a menu on two lines.
  const nav = header?.querySelector('.primary-nav');
  const navList = nav?.querySelector('.menu');
  if (nav && navList) {
    const inner = header.querySelector('.header-inner');
    const logo = header.querySelector('.brand img');
    const tools = header.querySelector('.header-tools');
    const fit = () => {
      header.classList.remove('nav-compact');
      header.style.removeProperty('--logo-h');
      if (getComputedStyle(nav).display === 'none') return;
      // The room the logo has: the bar less the menu (on one line it is as wide as it will be), the tools and the gaps.
      const gap = parseFloat(getComputedStyle(inner).columnGap) || 16;
      const room = inner.clientWidth - navList.scrollWidth - (tools ? tools.offsetWidth : 0) - gap * 2 - 8;
      const full = parseFloat(getComputedStyle(logo || inner).height) || 0;
      const ratio = logo ? (logo.naturalWidth / logo.naturalHeight || Number(logo.getAttribute('width')) / Number(logo.getAttribute('height')) || 4) : 0;
      if (!logo) { if (room < 0) header.classList.add('nav-compact'); return; }
      if (full * ratio <= room) return;
      const h = Math.floor(room / ratio);
      if (h >= 40) header.style.setProperty('--logo-h', h + 'px');
      else header.classList.add('nav-compact');
    };
    let fitTimer;
    addEventListener('resize', () => { clearTimeout(fitTimer); fitTimer = setTimeout(fit, 60); });
    if (logo && !logo.complete) logo.addEventListener('load', fit, { once: true });
    document.fonts?.ready.then(fit);
    fit();
  }
  backToTop?.addEventListener('click', e => {
    e.preventDefault();
    window.scrollTo({ top: 0, behavior: reduced ? 'auto' : 'smooth' });
    $('#main')?.focus({ preventScroll: true });
  });

  // ---------------------------------------------------------------- "Load more" in listings
  // The page links stay for search engines and without JavaScript; with it, the next page's posts are added here.
  $$('[data-load-more]').forEach(box => {
    const grid = box.previousElementSibling;
    let next = $('a[rel="next"]', box);
    if (!grid?.matches('[data-projects]') || !next) return;
    const button = document.createElement('button');
    button.type = 'button';
    button.className = 'load-more';
    button.textContent = 'Load more';
    $('.pagination', box).hidden = true;
    box.append(button);
    button.addEventListener('click', async () => {
      button.setAttribute('aria-busy', 'true');
      button.textContent = 'Loading…';
      try {
        const res = await fetch(next.href, { headers: { Accept: 'text/html' } });
        if (!res.ok) throw new Error(res.status);
        const doc = new DOMParser().parseFromString(await res.text(), 'text/html');
        const items = $$('[data-projects] > *', doc);
        const firstNew = items[0];
        grid.append(...items.map(n => document.importNode(n, true)));
        next = $('[data-load-more] a[rel="next"]', doc);
        // Move the keyboard to the first new post so it isn't left on a button that may go away.
        const link = firstNew && $$('[data-projects] > *', document)[grid.children.length - items.length]?.querySelector('.project-title a');
        link?.focus();
        if (!next) button.remove();
      } catch {
        // Fall back to the page links.
        button.remove();
        $('.pagination', box).hidden = false;
        return;
      }
      button.removeAttribute('aria-busy');
      button.textContent = 'Load more';
    });
  });
})();

// Page transitions: leaving for another page of the site shows the veil at once (the next page may take a moment).
(() => {
  const veil = document.querySelector('[data-page-veil]');
  if (!veil) return;
  const html = document.documentElement;
  let timer;
  const reset = () => html.classList.remove('is-leaving');
  document.addEventListener('click', e => {
    if (e.defaultPrevented || e.button !== 0 || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
    const a = e.target.closest && e.target.closest('a[href]');
    if (!a || (a.target && a.target !== '_self') || a.hasAttribute('download')) return;
    let u;
    try { u = new URL(a.href, location.href); } catch { return; }
    if (u.origin !== location.origin || !/^https?:$/.test(u.protocol)) return;
    if (u.pathname === location.pathname && u.search === location.search) return;
    if (/\.(pdf|jpe?g|png|webp|gif|zip|docx?)$/i.test(u.pathname) || /^\/dp-admin\//.test(u.pathname)) return;
    html.classList.add('is-leaving');
    clearTimeout(timer);
    timer = setTimeout(reset, 8000);
  });
  window.addEventListener('pageshow', reset);
})();
