// DotCFPress elements on the page: sliders, portfolio filters and "Load more", tabs, countdowns, video pop-ups and bars
// that fill when they come into view. Without JavaScript everything is still there: sliders scroll, every item shows.
(() => {
  'use strict';
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;

  // ---------------------------------------------------------------- sliders (scroll-snap rows with buttons and dots)
  $$('[data-dp-slider]').forEach(slider => {
    const track = slider.querySelector('.dp-slides');
    const slides = $$(':scope > *', track);
    if (slides.length < 2) return;
    slider.classList.add('is-ready');
    const perView = () => Math.max(1, Math.round(track.clientWidth / (slides[0].getBoundingClientRect().width || 1)));
    const pages = () => Math.max(1, Math.ceil(slides.length / perView()));
    // Positions come from the slides themselves: slides are often a fraction of a pixel wide (757.33px), and
    // page × clientWidth (a whole number) drifts a little further each slide, showing an edge of the next one.
    const offsetOf = p => slides[Math.min(slides.length - 1, p * perView())].offsetLeft - slides[0].offsetLeft;
    const current = () => {
      let best = 0;
      let dist = Infinity;
      for (let p = 0; p < pages(); p++) {
        const d = Math.abs(offsetOf(p) - track.scrollLeft);
        if (d < dist) { dist = d; best = p; }
      }
      return best;
    };
    const go = n => {
      const p = (n + pages()) % pages();
      track.scrollTo({ left: offsetOf(p), behavior: reduced ? 'auto' : 'smooth' });
    };
    const nav = document.createElement('div');
    nav.className = 'dp-slider-nav';
    nav.innerHTML = '<button type="button" class="dp-slider-prev" aria-label="Previous"><span aria-hidden="true">‹</span></button><div class="dp-slider-dots" role="group" aria-label="Slides"></div><button type="button" class="dp-slider-next" aria-label="Next"><span aria-hidden="true">›</span></button>';
    if (slider.hasAttribute('data-arrows-only')) nav.querySelector('.dp-slider-dots').hidden = true;
    slider.append(nav);
    const dots = nav.querySelector('.dp-slider-dots');
    const drawDots = () => {
      dots.innerHTML = Array.from({ length: pages() }, (_, i) => `<button type="button" aria-label="Slide ${i + 1}"></button>`).join('');
      mark();
    };
    const mark = () => $$('button', dots).forEach((d, i) => d.setAttribute('aria-current', String(i === current())));
    nav.querySelector('.dp-slider-prev').addEventListener('click', () => { go(current() - 1); stop(); });
    nav.querySelector('.dp-slider-next').addEventListener('click', () => { go(current() + 1); stop(); });
    dots.addEventListener('click', e => { const b = e.target.closest('button'); if (b) { go($$('button', dots).indexOf(b)); stop(); } });
    let t;
    track.addEventListener('scroll', () => { clearTimeout(t); t = setTimeout(mark, 80); }, { passive: true });
    addEventListener('resize', drawDots);
    drawDots();
    // Autoplay, paused while the pointer or the keyboard is on it, and for people who prefer less motion.
    let timer = null;
    const ms = Number(slider.dataset.autoplay) || 0;
    const start = () => { if (ms > 0 && !reduced && !timer) timer = setInterval(() => go(current() + 1), ms); };
    const stop = () => { clearInterval(timer); timer = null; };
    slider.addEventListener('pointerenter', stop);
    slider.addEventListener('pointerleave', start);
    slider.addEventListener('focusin', stop);
    start();
  });

  // ---------------------------------------------------------------- portfolio: filter and "Load more"
  $$('[data-dp-portfolio]').forEach(box => {
    const items = $$('.dp-pf-item', box);
    const step = Number(box.dataset.show) || 0;
    const more = box.querySelector('[data-dp-more]');
    let filter = '*';
    let limit = step || Infinity;
    const draw = () => {
      let shown = 0;
      let matching = 0;
      for (const it of items) {
        const match = filter === '*' || (' ' + it.dataset.cats + ' ').includes(' ' + filter + ' ');
        if (match) matching++;
        const show = match && shown < limit;
        if (show) shown++;
        it.hidden = !show;
      }
      if (more) more.closest('.dp-pf-more').hidden = shown >= matching;
    };
    box.querySelectorAll('[data-filter]').forEach(b => b.addEventListener('click', () => {
      filter = b.dataset.filter;
      limit = step || Infinity;
      box.querySelectorAll('[data-filter]').forEach(x => x.setAttribute('aria-pressed', String(x === b)));
      draw();
    }));
    more?.addEventListener('click', () => {
      const before = items.filter(i => !i.hidden).length;
      limit += step;
      draw();
      // The keyboard goes to the first project just shown.
      items.filter(i => !i.hidden)[before]?.querySelector('.dp-pf-title a')?.focus();
    });
    draw();

    // On pages of their own (/gallery/page/2/): "Load more" is a link to the next page, brought in here without leaving.
    const next = box.querySelector('[data-dp-next]');
    if (!next) return;
    box.querySelector('.dp-pf-pages')?.setAttribute('hidden', '');
    next.addEventListener('click', async e => {
      if (e.metaKey || e.ctrlKey || e.shiftKey || e.button) return;
      e.preventDefault();
      if (next.getAttribute('aria-busy') === 'true') return;
      next.setAttribute('aria-busy', 'true');
      const href = next.href;
      try {
        const res = await fetch(href, { credentials: 'same-origin' });
        if (!res.ok) throw new Error(res.status);
        const doc = new DOMParser().parseFromString(await res.text(), 'text/html');
        const fresh = [...doc.querySelectorAll('[data-dp-portfolio] .dp-pf-item')];
        if (!fresh.length) throw new Error('empty');
        const grid = box.querySelector('.dp-pf-grid');
        const added = fresh.map(it => grid.appendChild(document.importNode(it, true)));
        const after = doc.querySelector('[data-dp-next]');
        if (after) next.href = new URL(after.getAttribute('href'), href).href;
        else next.closest('.dp-pf-more').remove();
        added[0]?.querySelector('.dp-pf-title a')?.focus({ preventScroll: true });
      } catch (err) {
        location.href = href;
      } finally {
        next.removeAttribute('aria-busy');
      }
    });
  });

  // ---------------------------------------------------------------- tabs
  $$('[data-dp-tabs]').forEach(box => {
    const tabs = $$('[role="tab"]', box);
    const panels = $$('[role="tabpanel"]', box);
    const select = i => {
      tabs.forEach((t, j) => { t.setAttribute('aria-selected', String(i === j)); t.tabIndex = i === j ? 0 : -1; });
      panels.forEach((p, j) => { p.hidden = i !== j; });
    };
    tabs.forEach((t, i) => {
      t.addEventListener('click', () => select(i));
      t.addEventListener('keydown', e => {
        const n = e.key === 'ArrowRight' ? i + 1 : e.key === 'ArrowLeft' ? i - 1 : e.key === 'Home' ? 0 : e.key === 'End' ? tabs.length - 1 : null;
        if (n === null) return;
        e.preventDefault();
        const k = (n + tabs.length) % tabs.length;
        select(k);
        tabs[k].focus();
      });
    });
    select(0);
  });

  // ---------------------------------------------------------------- countdowns
  $$('[data-dp-countdown]').forEach(box => {
    const end = new Date(box.dataset.dpCountdown).getTime();
    if (!end) return;
    const parts = $$('[data-unit]', box);
    const tick = () => {
      let s = Math.max(0, Math.floor((end - Date.now()) / 1000));
      const v = { days: Math.floor(s / 86400), hours: Math.floor(s / 3600) % 24, minutes: Math.floor(s / 60) % 60, seconds: s % 60 };
      parts.forEach(p => { p.textContent = String(v[p.dataset.unit]).padStart(2, '0'); });
      if (s > 0) setTimeout(tick, 1000);
    };
    tick();
  });

  // ---------------------------------------------------------------- video pop-ups
  $$('[data-dp-video]').forEach(link => link.addEventListener('click', e => {
    const src = link.dataset.dpVideo;
    if (!src) return;
    e.preventDefault();
    const dlg = document.createElement('dialog');
    dlg.className = 'dp-video-dialog';
    dlg.innerHTML = `<button type="button" class="dp-video-close" aria-label="Close">×</button><div class="dp-embed"><iframe src="${src}" title="${link.getAttribute('aria-label') || 'Video'}" allow="autoplay; fullscreen; picture-in-picture" allowfullscreen></iframe></div>`;
    document.body.append(dlg);
    dlg.addEventListener('close', () => dlg.remove());
    dlg.querySelector('.dp-video-close').addEventListener('click', () => dlg.close());
    dlg.addEventListener('click', ev => { if (ev.target === dlg) dlg.close(); });
    dlg.showModal();
  }));

  // ---------------------------------------------------------------- bars and charts fill when they come into view
  const fill = $$('[data-dp-fill]');
  if (fill.length && 'IntersectionObserver' in window && !reduced) {
    fill.forEach(n => n.classList.add('dp-unfilled'));
    const io = new IntersectionObserver(entries => entries.forEach(en => {
      if (!en.isIntersecting) return;
      en.target.classList.remove('dp-unfilled');
      io.unobserve(en.target);
    }), { threshold: .3 });
    fill.forEach(n => io.observe(n));
  }
})();

// The edit button, for whoever is signed in to the administration on this browser: admin.js keeps a "dp-editor" mark
// (the time a sign-in would run out). Every visitor gets the same page, so it stays cacheable; the button is built here,
// from the page's <meta name="dp-edit">. The administration still asks to sign in when the session has ended.
(() => {
  'use strict';
  let until = 0;
  try {
    until = Number(localStorage.getItem('dp-editor')) || 0;
    if (sessionStorage.getItem('dp-editbar-hidden')) return;
  } catch (e) { return; }
  const meta = document.querySelector('meta[name="dp-edit"]');
  if (!meta || until < Date.now() || window.top !== window) return;
  const bar = document.createElement('div');
  bar.className = 'dp-editbar';
  bar.setAttribute('role', 'region');
  bar.setAttribute('aria-label', 'Site administration');
  const link = (href, text, cls) => {
    const a = document.createElement('a');
    a.href = href;
    a.textContent = text;
    if (cls) a.className = cls;
    bar.append(a);
  };
  if (meta.content) link(meta.content, '\u270E ' + (meta.dataset.label || 'Edit'), 'dp-editbar__edit');
  link(meta.dataset.admin || '/dp-admin/', 'Dashboard');
  const close = document.createElement('button');
  close.type = 'button';
  close.textContent = '\u00D7';
  close.title = 'Hide until the next visit';
  close.setAttribute('aria-label', 'Hide the edit bar until the next visit');
  close.addEventListener('click', () => {
    bar.remove();
    try { sessionStorage.setItem('dp-editbar-hidden', '1'); } catch (e) { /* stays hidden on this page only */ }
  });
  bar.append(close);
  document.body.append(bar);
})();
