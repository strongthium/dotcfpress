// DotCFPress administration. Plain modern JavaScript, no build step. Each part starts only on the pages that have it.
(() => {
  'use strict';
  const $ = (sel, root = document) => root.querySelector(sel);
  const $$ = (sel, root = document) => [...root.querySelectorAll(sel)];
  const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
  const debounce = (fn, ms) => { let t; return (...a) => { clearTimeout(t); t = setTimeout(() => fn(...a), ms); }; };

  // ------------------------------------------------------------ basics

  // The front end's edit button (blocks.js) shows while this mark lasts. Every page of the administration renews it
  // for those who may edit pages, for as long as a sign-in lasts without a visit here (4 hours, Application.cfc).
  try {
    if (document.body.hasAttribute('data-dp-editor')) localStorage.setItem('dp-editor', String(Date.now() + 4 * 3600e3));
    else localStorage.removeItem('dp-editor');
  } catch (e) { /* no storage: no edit button */ }

  function toast(message, type = 'good') {
    const box = $('.toasts');
    if (!box) return;
    const el = document.createElement('div');
    el.className = `toast toast-${type}`;
    el.textContent = message;
    box.append(el);
    setTimeout(() => el.remove(), 5000);
  }

  async function api(action, body, query = '') {
    const opts = { method: body === undefined ? 'GET' : 'POST', headers: { 'X-DP-CSRF': window.DP.csrf }, credentials: 'same-origin' };
    if (body instanceof FormData) opts.body = body;
    else if (body !== undefined) { opts.body = JSON.stringify(body); opts.headers['Content-Type'] = 'application/json'; }
    const res = await fetch(`api.cfm?action=${encodeURIComponent(action)}${query}`, opts);
    let data = {};
    try { data = await res.json(); } catch { data = { error: `The server answered ${res.status}` }; }
    if (!res.ok || data.error) throw new Error(data.error || `The server answered ${res.status}`);
    return data;
  }

  document.addEventListener('click', e => {
    const c = e.target.closest('[data-confirm]');
    if (c && !confirm(c.dataset.confirm)) { e.preventDefault(); e.stopPropagation(); }
  }, true);

  // Copy buttons: data-copy holds the text.
  document.addEventListener('click', async e => {
    const b = e.target.closest('[data-copy]');
    if (!b) return;
    try { await navigator.clipboard.writeText(b.dataset.copy); b.textContent = 'Copied'; } catch { b.textContent = 'Select and copy them by hand'; }
  });

  $('[data-toggle-sidebar]')?.addEventListener('click', e => {
    const open = document.body.classList.toggle('sidebar-open');
    e.currentTarget.setAttribute('aria-expanded', String(open));
  });

  $$('input[type=color][data-color-for]').forEach(picker => {
    const text = document.getElementById(picker.dataset.colorFor);
    if (!text) return;
    picker.addEventListener('input', () => { text.value = picker.value; });
    text.addEventListener('input', () => { if (/^#[0-9a-f]{6}$/i.test(text.value)) picker.value = text.value; });
  });

  $$('[data-busy-form]').forEach(f => f.addEventListener('submit', () => {
    const b = $('button[type=submit]', f);
    if (b) { b.disabled = true; b.textContent = 'Working…'; }
    $('[data-busy-text]', f)?.removeAttribute('hidden');
  }));

  // ------------------------------------------------------------ image grids that load as they scroll

  // Images arrive in blocks of five rows: as many as fit across the grid (9rem tiles, .75rem apart, as the tiles view
  // lays them out), times five. The next block loads when the end of the grid comes into view, in the page or in a
  // dialog's scrolling box, or with the "Load more" button there (keyboard, older browsers). One per grid: called
  // again for the same grid, it takes the new options. opts: fetch(page, perPage) → {items, total, pages},
  // render(item) → element, empty() → text, after(items, page) once a block is in.
  const GRID_ROWS = 5;
  function scrollGrid(grid, options) {
    if (grid.scrollGrid) { Object.assign(grid.scrollGrid.opts, options); return grid.scrollGrid; }
    const opts = { ...options };
    const more = document.createElement('div');
    more.className = 'grid-more';
    more.innerHTML = '<button type="button" class="btn small ghost">Load more</button><span class="muted small" aria-live="polite"></span>';
    const btn = $('button', more), note = $('span', more);
    let page = 0, pages = 0, perPage = 0, run = 0, busy = false;
    const blockSize = () => {
      const rem = parseFloat(getComputedStyle(document.documentElement).fontSize) || 16;
      const width = grid.clientWidth;
      const cols = width ? Math.max(1, Math.floor((width + .75 * rem) / (9.75 * rem))) : 6;
      return Math.min(200, cols * GRID_ROWS);
    };
    const io = 'IntersectionObserver' in window
      ? new IntersectionObserver(seen => { if (seen.some(x => x.isIntersecting)) next(); }, { rootMargin: '0px 0px 300px 0px' })
      : null;
    async function next() {
      if (busy || (pages && page >= pages)) return;
      busy = true;
      const mine = run;
      btn.disabled = true;
      note.textContent = 'Loading…';
      let data;
      try { data = await opts.fetch(page + 1, perPage); } catch (err) {
        if (mine !== run) return;
        busy = false; btn.disabled = false;
        if (page) note.textContent = err.message; else grid.innerHTML = `<p class="err">${esc(err.message)}</p>`;
        return;
      }
      if (mine !== run) return; // a newer search started meanwhile
      page++;
      pages = data.pages;
      if (page === 1) grid.innerHTML = data.items.length ? '' : `<p class="muted">${esc(opts.empty?.() || 'Nothing found.')}</p>`;
      for (const item of data.items) grid.append(opts.render(item));
      opts.after?.(data.items, page);
      const done = page >= pages;
      note.textContent = done ? (page > 1 ? `All ${data.total} shown` : '') : `${Math.min(data.total, page * perPage)} of ${data.total}`;
      btn.hidden = done;
      btn.disabled = false;
      busy = false;
      if (data.items.length) grid.append(more); // always last
      // Watched afresh: the observer answers at once when the end is still in view (a block too short to fill the box).
      if (io && !done) { io.unobserve(more); io.observe(more); }
    }
    btn.addEventListener('click', next);
    grid.scrollGrid = {
      opts,
      next,
      /** From the first block again (a new search, filter or upload). */
      reset() {
        run++;
        busy = false; page = 0; pages = 0;
        io?.unobserve(more);
        perPage = blockSize();
        grid.innerHTML = '<p class="muted">Loading…</p>';
        next();
      }
    };
    return grid.scrollGrid;
  }

  // ------------------------------------------------------------ the media picker

  // The "Not used yet" switch each image browser has: only items no page, post or setting uses.
  const unusedOn = box => !!box && !!$('[data-unused]', box)?.checked;
  const unusedQs = box => unusedOn(box) ? '&unused=1' : '';

  const picker = $('#media-picker');
  let pickerResolve = null;

  // The picker's grid, from the first block again (the search box and the "Not used yet" switch as they are).
  function loadPicker() {
    scrollGrid($('[data-picker-grid]', picker), {
      fetch: (p, n) => api('media.list', undefined, `&images=1&page=${p}&perPage=${n}&q=${encodeURIComponent($('[data-picker-search]', picker).value)}${unusedQs(picker)}`),
      render: m => {
        const b = document.createElement('button');
        b.type = 'button';
        b.className = 'tile';
        b.innerHTML = `<img src="${esc(m.thumb)}" alt="" loading="lazy"><span>${esc(m.alt || m.title)}</span>`;
        b.addEventListener('click', () => { picker.close(); pickerResolve?.(m); pickerResolve = null; });
        return b;
      },
      empty: () => unusedOn(picker) ? 'Every image is used somewhere.' : 'No images yet. Upload one.'
    }).reset();
  }

  function pickImage() {
    if (!picker) return Promise.resolve(null);
    return new Promise(resolve => {
      pickerResolve = resolve;
      picker.showModal();
      loadPicker();
    });
  }

  if (picker) {
    picker.addEventListener('close', () => { if (pickerResolve) { pickerResolve(null); pickerResolve = null; } });
    $('[data-picker-search]', picker).addEventListener('input', debounce(() => loadPicker(), 300));
    $('[data-unused]', picker)?.addEventListener('change', () => loadPicker());
    $('[data-picker-upload]', picker).addEventListener('change', async e => {
      const status = $('[data-picker-status]', picker);
      const entries = await askUpload([...e.target.files]);
      e.target.value = '';
      if (!entries) return;
      try {
        const items = await uploadEach(entries, (i, n) => { status.textContent = `Uploading ${i + 1} of ${n}…`; });
        status.textContent = renamedNote(entries, items);
        const bad = items.filter(i => i.error);
        if (bad.length) toast(bad.map(b => `${b.name}: ${b.error}`).join(' '), 'bad');
        loadPicker();
      } catch (err) { status.textContent = err.message; }
    });
  }

  async function upload(files) {
    const fd = new FormData();
    for (const f of files) fd.append('file', f, f.name);
    fd.append('_csrf', window.DP.csrf);
    return (await api('media.upload', fd)).items;
  }

  // ------------------------------------------------------------ the upload dialog: a name and "copy details from" per file

  const slugify = t => t.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().replace(/['’‘]/g, '')
    .replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '').slice(0, 60).replace(/-+$/, '');
  // The name an item's files share: its address without the size (-1280) and the extension.
  const stemOf = m => (m.url || '').split('/').pop().replace(/\.[a-z0-9]+$/i, '').replace(/-\d{2,4}$/, '');
  const upDialog = $('#upload-dialog');

  /** Asks for each file's name and details source; resolves to [{file, name, from}] or null (cancelled). */
  function askUpload(files) {
    if (!upDialog || !files.length) return Promise.resolve(files.map(f => ({ file: f, name: '', from: null })));
    const rows = $('[data-up-rows]', upDialog), choose = $('[data-up-choose]', upDialog), grid = $('[data-up-grid]', upDialog);
    const entries = files.map(f => ({ file: f, name: slugify(f.name.replace(/\.[^.]+$/, '')), from: null, touched: false }));
    let target = null; // the entry being given a source, or 'all'
    rows.replaceChildren();
    $('[data-up-all]', upDialog).hidden = files.length < 2;
    $('[data-up-ok]', upDialog).textContent = files.length > 1 ? `Upload ${files.length} files` : 'Upload';
    const paint = e => {
      const label = $('[data-from-label]', e.row), clear = $('[data-from-clear]', e.row);
      label.innerHTML = e.from ? `<img src="${esc(e.from.thumb)}" alt=""> <span>${esc(e.from.title || e.from.alt)}</span>` : '<span class="muted">Not copied: described as new</span>';
      clear.hidden = !e.from;
    };
    const setFrom = (e, m) => {
      e.from = m;
      // A name nobody has typed follows the source's, so the copy is named like it (made unique when uploaded).
      if (m && !e.touched) { e.name = stemOf(m); $('[data-name]', e.row).value = e.name; }
      paint(e);
    };
    for (const e of entries) {
      e.row = document.createElement('div');
      e.row.className = 'up-row';
      const ext = (e.file.name.split('.').pop() || '').toLowerCase();
      const thumb = esc(ext.toUpperCase());
      e.row.innerHTML = `<div class="up-thumb">${thumb}</div><div class="up-fields">
        <label>File name<span class="up-name"><input data-name required pattern=".*[A-Za-z0-9].*" value="${esc(e.name)}" spellcheck="false"><span class="muted small">.${esc(ext === 'svg' || ext === 'pdf' || ext === 'gif' ? ext : 'webp')}</span></span></label>
        <div class="up-from"><button type="button" class="btn small" data-from>Copy details from…</button><span data-from-label></span><button type="button" class="btn small ghost" data-from-clear hidden>Remove</button></div>
        <span class="muted small">${esc(e.file.name)}</span></div>`;
      $('[data-name]', e.row).addEventListener('input', ev => { e.name = ev.target.value; e.touched = true; });
      $('[data-from]', e.row).addEventListener('click', () => openChoose(e));
      $('[data-from-clear]', e.row).addEventListener('click', () => setFrom(e, null));
      rows.append(e.row);
      paint(e);
      // The preview is read in as a data: address: the site's Content-Security-Policy allows data: images, not blob:.
      if (e.file.type.startsWith('image/') && e.file.size < 25 * 1048576) {
        const reader = new FileReader();
        reader.onload = () => { $('.up-thumb', e.row).innerHTML = `<img src="${esc(reader.result)}" alt="">`; };
        reader.readAsDataURL(e.file);
      }
    }
    function loadChoose() {
      scrollGrid(grid, {
        fetch: (p, n) => api('media.list', undefined, `&images=1&page=${p}&perPage=${n}&q=${encodeURIComponent($('[data-up-search]', upDialog).value)}${unusedQs(choose)}`),
        render: m => {
          const b = document.createElement('button');
          b.type = 'button';
          b.className = 'tile';
          b.innerHTML = `<img src="${esc(m.thumb)}" alt="" loading="lazy"><span>${esc(m.alt || m.title)}</span>`;
          b.addEventListener('click', () => {
            if (target === 'all') entries.forEach(x => setFrom(x, m)); else setFrom(target, m);
            closeChoose();
          });
          return b;
        },
        empty: () => 'Nothing found.'
      }).reset();
    }
    function openChoose(t) {
      target = t;
      $('[data-up-choose-title]', upDialog).textContent = t === 'all' ? 'Copy details into every file from' : `Copy details into ${t.file.name} from`;
      rows.hidden = true; choose.hidden = false;
      const search = $('[data-up-search]', upDialog);
      search.value = ''; search.focus();
      loadChoose();
    }
    function closeChoose() { choose.hidden = true; rows.hidden = false; target = null; }
    $('[data-up-search]', upDialog).oninput = debounce(() => loadChoose(), 300);
    const chooseUnused = $('[data-unused]', choose);
    if (chooseUnused) chooseUnused.onchange = () => loadChoose();
    // Enter in the search box searches; it must not submit (and close) the dialog.
    $('[data-up-search]', upDialog).onkeydown = ev => { if (ev.key === 'Enter') { ev.preventDefault(); loadChoose(); } };
    $('[data-up-choose-close]', upDialog).onclick = closeChoose;
    $('[data-up-from-all]', upDialog).onclick = () => openChoose('all');
    closeChoose();
    return new Promise(resolve => {
      upDialog.onclose = () => {
        resolve(upDialog.returnValue === 'ok' ? entries.map(e => ({ file: e.file, name: slugify(e.name) || slugify(e.file.name), from: e.from })) : null);
      };
      upDialog.returnValue = '';
      upDialog.showModal();
    });
  }

  /** Uploads each file with its chosen name and details source, one request each; returns the API's items. */
  async function uploadEach(entries, progress) {
    const out = [];
    for (const [i, e] of entries.entries()) {
      progress?.(i, entries.length, e);
      const fd = new FormData();
      fd.append('file', e.file, e.file.name);
      if (e.name) fd.append('fileName', e.name);
      if (e.from) fd.append('metaFrom', e.from.id);
      fd.append('_csrf', window.DP.csrf);
      try { out.push(...(await api('media.upload', fd)).items); }
      catch (err) { out.push({ error: err.message, name: e.file.name }); }
    }
    return out;
  }

  /** "Saved as …" for files whose name had to be changed to stay unique. */
  const renamedNote = (entries, items) => items.map((m, i) => (!m.error && entries[i]?.name && stemOf(m) !== entries[i].name) ? `${entries[i].name} was taken, saved as ${stemOf(m)}.` : '').filter(Boolean).join(' ');

  $$('[data-media-field]').forEach(field => {
    const input = $('input[type=hidden]', field);
    const preview = $('.media-preview', field);
    const clear = $('[data-clear]', field);
    $('[data-choose]', field).addEventListener('click', async () => {
      const m = await pickImage();
      if (!m) return;
      input.value = m.id;
      preview.innerHTML = `<img src="${esc(m.thumb)}" alt="">`;
      clear.hidden = false;
      input.dispatchEvent(new Event('change', { bubbles: true }));
    });
    clear.addEventListener('click', () => {
      input.value = 0;
      preview.innerHTML = '';
      clear.hidden = true;
      input.dispatchEvent(new Event('change', { bubbles: true }));
    });
  });

  // ------------------------------------------------------------ the editor

  const editorForm = $('[data-editor-form]');
  if (editorForm) {
    const area = $('[data-rte-area]', editorForm);
    const source = $('[data-rte-source]', editorForm);
    const rte = $('[data-rte]', editorForm);
    let sourceMode = false;
    area.innerHTML = source.value || '<p><br></p>';
    document.execCommand('defaultParagraphSeparator', false, 'p');

    // In the page builder the builder writes the HTML into source; only the classic editor syncs it from the area.
    const sync = () => { if (!sourceMode && editorForm.dataset.mode !== 'builder') source.value = tidy(area.innerHTML); };
    const tidy = html => html.replace(/ data-rte-selected=""/g, '').replace(/<p><br><\/p>$/, '').replace(/&nbsp;/g, ' ').trim();

    $$('[data-cmd]', rte).forEach(b => b.addEventListener('click', () => {
      area.focus();
      const cmd = b.dataset.cmd;
      if (cmd === 'createLink') {
        const href = prompt('Link to (https://… or /a-page/)');
        if (!href || /^\s*javascript:/i.test(href)) return;
        document.execCommand('createLink', false, href);
      } else document.execCommand(cmd, false, null);
      sync(); analyze();
    }));
    $('[data-block]', rte).addEventListener('change', e => {
      area.focus();
      document.execCommand('formatBlock', false, e.target.value);
      e.target.value = 'p';
      sync(); analyze();
    });
    $('[data-shortcode]', rte).addEventListener('change', e => {
      if (!e.target.value) return;
      if (sourceMode) source.setRangeText(e.target.value, source.selectionStart, source.selectionEnd, 'end');
      else { area.focus(); document.execCommand('insertText', false, e.target.value); }
      e.target.value = '';
      sync(); analyze();
    });
    $('[data-insert-image]', rte).addEventListener('click', async () => {
      const range = saveRange();
      const m = await pickImage();
      if (!m) return;
      const html = `<img src="${esc(m.url)}" data-media-id="${m.id}" alt="${esc(m.alt)}" width="${m.width}" height="${m.height}">`;
      if (sourceMode) { source.setRangeText(html, source.selectionStart, source.selectionEnd, 'end'); return; }
      area.focus();
      restoreRange(range);
      document.execCommand('insertHTML', false, html);
      sync(); analyze();
      if (!m.alt) toast('That image has no alternative text yet: add it in Media.', 'ok');
    });
    $('[data-source]', rte).addEventListener('click', e => {
      sourceMode = !sourceMode;
      unpick();
      if (sourceMode) { source.value = tidy(area.innerHTML); rte.classList.add('source-mode'); }
      else { area.innerHTML = source.value; rte.classList.remove('source-mode'); }
      e.currentTarget.setAttribute('aria-pressed', String(sourceMode));
    });
    area.addEventListener('input', () => { if (picked && !area.contains(picked.node)) unpick(); sync(); analyze(); });
    source.addEventListener('input', () => analyze());
    area.addEventListener('keydown', e => {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') { e.preventDefault(); $('[data-cmd=createLink]', rte).click(); }
    });
    // Pasted content keeps its structure, not its styling.
    area.addEventListener('paste', e => {
      const html = e.clipboardData.getData('text/html');
      const text = e.clipboardData.getData('text/plain');
      e.preventDefault();
      if (html) document.execCommand('insertHTML', false, cleanPaste(html));
      else document.execCommand('insertText', false, text);
      sync(); analyze();
    });
    editorForm.addEventListener('submit', sync);

    function saveRange() { const s = getSelection(); return s.rangeCount && area.contains(s.anchorNode) ? s.getRangeAt(0).cloneRange() : null; }
    function restoreRange(r) { if (!r) return; const s = getSelection(); s.removeAllRanges(); s.addRange(r); }
    function cleanPaste(html) {
      const doc = new DOMParser().parseFromString(html, 'text/html');
      const allowed = new Set(['P', 'H2', 'H3', 'H4', 'UL', 'OL', 'LI', 'STRONG', 'B', 'EM', 'I', 'A', 'BLOCKQUOTE', 'PRE', 'CODE', 'TABLE', 'THEAD', 'TBODY', 'TR', 'TH', 'TD', 'BR']);
      const walk = node => {
        for (const child of [...node.children]) {
          walk(child);
          if (!allowed.has(child.tagName)) { child.replaceWith(...child.childNodes); continue; }
          for (const a of [...child.attributes]) if (!(child.tagName === 'A' && a.name === 'href')) child.removeAttribute(a.name);
          if (child.tagName === 'A' && /^\s*javascript:/i.test(child.getAttribute('href') || '')) child.removeAttribute('href');
        }
      };
      walk(doc.body);
      return doc.body.innerHTML.replace(/<b>/g, '<strong>').replace(/<\/b>/g, '</strong>').replace(/<i>/g, '<em>').replace(/<\/i>/g, '</em>');
    }

    // Clicking a link, a button or an image in the content selects it; its settings appear in the sidebar. Clicking
    // the empty part of a section or column with a background image selects that image.
    const insp = $('[data-rte-inspector]', editorForm);
    let picked = null;
    const BTN_STYLES = [['primary', 'Filled'], ['outline', 'Outline'], ['link', 'Text link']];
    const BG = /--dpb-(image|col-image)\s*:\s*url\((['"]?)(.*?)\2\)/;
    const bgOf = n => { const m = BG.exec(n.getAttribute?.('style') || ''); return m ? m[3] : ''; };
    const safeHref = v => (/^\s*javascript:/i.test(v) ? '' : v.trim());
    const changed = () => { sync(); analyze(); };

    function targetAt(t) {
      if (!t || t === area || !area.contains(t)) return null;
      const im = t.closest('img');
      if (im) return ['image', im];
      const a = t.closest('a');
      if (a && area.contains(a)) {
        // A linked picture (a banner, a portfolio tile): the image, with its link. Its words are typed in place.
        const pic = $('img', a);
        return pic ? ['image', pic] : ['link', a];
      }
      // In text the click is for typing.
      if (t.closest('h1, h2, h3, h4, h5, h6, p, li, blockquote, figcaption, pre, td, th, cite')) return null;
      for (let n = t; n && n !== area; n = n.parentElement) {
        if (bgOf(n)) return ['background', n];
        const inner = $(':scope > img, :scope > picture > img', n); // a hero slide's picture behind its words
        if (inner) return ['image', inner];
      }
      return null;
    }
    function pick(kind, node) {
      if (picked && picked.node !== node) picked.node.removeAttribute('data-rte-selected');
      picked = { kind, node };
      node.setAttribute('data-rte-selected', '');
      drawPicked();
    }
    function unpick() {
      picked?.node.removeAttribute('data-rte-selected');
      picked = null;
      if (insp) { insp.hidden = true; insp.innerHTML = ''; }
    }
    function drawPicked() {
      const { kind, node } = picked;
      const field = (id, label, control, help = '') => `<div class="field"><label for="${id}">${esc(label)}</label>${control}${help ? `<p class="help">${esc(help)}</p>` : ''}</div>`;
      const isBtn = kind === 'link' && node.classList.contains('dpb-btn');
      const img = kind === 'image' ? node : kind === 'link' ? $('img', node) : null;
      const link = kind === 'link' ? node : kind === 'image' ? node.closest('a') : null;
      let html = `<div class="rte-insp-head"><h2>${kind === 'background' ? 'Background image' : kind === 'image' ? 'Image' : isBtn ? 'Button' : 'Link'}</h2><button type="button" class="btn small ghost" data-p-close title="Deselect (Esc)">✕</button></div>`;
      if (kind === 'link') {
        if ([...node.children].every(c => c.tagName === 'BR')) html += field('rte-p-text', 'Text', `<input id="rte-p-text" value="${esc(node.textContent.trim())}" data-p="text">`);
        html += field('rte-p-href', 'Link to', `<input id="rte-p-href" value="${esc(node.getAttribute('href') || '')}" placeholder="/contact/ or https://…" list="dpb-pages" data-p="href">`);
        if (isBtn) html += `<div class="field dpb-field"><span class="dpb-label">Style</span><div class="dpb-seg" role="radiogroup" aria-label="Style">${BTN_STYLES.map(([v, l]) => `<button type="button" role="radio" aria-checked="${node.classList.contains('dpb-btn-' + v)}" data-p-style="${v}">${l}</button>`).join('')}</div></div>`;
      }
      if (img) {
        html += `<div class="dpb-media"><img src="${esc(img.currentSrc || img.src)}" alt=""></div><div class="row wrap"><button type="button" class="btn small" data-p-replace>Replace image</button></div>`;
        html += field('rte-p-alt', 'Alternative text', `<input id="rte-p-alt" value="${esc(img.getAttribute('alt') || '')}" data-p="alt">`, 'What the image shows, for people who can\'t see it.');
        if (kind === 'image') html += field('rte-p-imglink', 'Link to', `<input id="rte-p-imglink" value="${esc(link?.getAttribute('href') || '')}" placeholder="Empty: no link" list="dpb-pages" data-p="imglink">`);
      }
      if (kind === 'background') {
        html += `<div class="dpb-media"><img src="${esc(bgOf(node))}" alt=""></div><div class="row wrap"><button type="button" class="btn small" data-p-replace>Replace image</button><button type="button" class="btn small ghost danger" data-p-clear-bg>Remove</button></div>`;
      }
      if (link) html += `<label class="switch"><input type="checkbox" data-p="newTab"${link.target === '_blank' ? ' checked' : ''}><span class="track"></span> Open in a new tab</label>`;
      if (kind !== 'background') {
        html += `<div class="row wrap" style="margin-top:.75rem">${kind === 'link' && !isBtn ? '<button type="button" class="btn small ghost" data-p-unlink>Remove the link</button>' : ''}<button type="button" class="btn small ghost danger" data-p-delete>Delete ${kind === 'image' ? 'image' : isBtn ? 'button' : 'link and text'}</button></div>`;
      }
      insp.innerHTML = html;
      insp.hidden = false;
    }
    function swapImage(im, m) {
      const pic = im.parentElement?.tagName === 'PICTURE' ? im.parentElement : null;
      if (pic) pic.replaceWith(im); // the page makes its own <picture> from data-media-id
      im.src = m.url;
      im.removeAttribute('srcset');
      im.removeAttribute('sizes');
      im.setAttribute('data-media-id', m.id);
      im.alt = m.alt || '';
      if (m.width) { im.setAttribute('width', m.width); im.setAttribute('height', m.height); } else { im.removeAttribute('width'); im.removeAttribute('height'); }
    }

    if (insp) {
      area.addEventListener('click', e => { const hit = targetAt(e.target); if (hit) pick(...hit); else if (picked) unpick(); });
      area.addEventListener('keydown', e => { if (e.key === 'Escape' && picked) unpick(); });
      $$('[data-editor-switch]', editorForm).forEach(b => b.addEventListener('click', unpick));
      insp.addEventListener('input', e => {
        if (!picked) return;
        const { kind, node } = picked;
        const t = e.target;
        const img = kind === 'image' ? node : $('img', node);
        if (t.dataset.p === 'text') node.textContent = t.value;
        else if (t.dataset.p === 'href') node.setAttribute('href', safeHref(t.value));
        else if (t.dataset.p === 'alt' && img) img.alt = t.value;
        else if (t.dataset.p === 'imglink') { const a = node.closest('a'); if (a && safeHref(t.value)) a.setAttribute('href', safeHref(t.value)); return; }
        else if (t.dataset.p === 'newTab') {
          const a = kind === 'link' ? node : node.closest('a');
          if (t.checked) { a.target = '_blank'; a.rel = 'noopener'; } else { a.removeAttribute('target'); a.removeAttribute('rel'); }
        }
        changed();
      });
      // An image's link: added, changed or taken away once the address is typed.
      insp.addEventListener('change', e => {
        if (!picked || e.target.dataset.p !== 'imglink') return;
        const im = picked.node;
        const href = safeHref(e.target.value);
        const a = im.closest('a');
        const outer = im.parentElement?.tagName === 'PICTURE' ? im.parentElement : im;
        if (!href && a) a.replaceWith(...a.childNodes);
        else if (href && !a) { const w = document.createElement('a'); w.href = href; outer.replaceWith(w); w.append(outer); }
        changed();
        drawPicked();
      });
      insp.addEventListener('click', async e => {
        const b = e.target.closest('button');
        if (!b || !picked) return;
        const { kind, node } = picked;
        if (b.dataset.pClose !== undefined) { unpick(); return; }
        if (b.dataset.pStyle) {
          BTN_STYLES.forEach(([v]) => node.classList.remove('dpb-btn-' + v));
          node.classList.add('dpb-btn-' + b.dataset.pStyle);
        } else if (b.dataset.pReplace !== undefined) {
          const m = await pickImage();
          if (!m || !picked) return;
          if (kind === 'background') node.setAttribute('style', node.getAttribute('style').replace(BG, (_, p) => `--dpb-${p}:url('${m.url.replace(/'/g, '%27')}')`));
          else swapImage(kind === 'image' ? node : $('img', node), m);
          if (kind !== 'background' && !m.alt) toast('That image has no alternative text yet: add it here or in Media.', 'ok');
        } else if (b.dataset.pClearBg !== undefined) {
          node.setAttribute('style', node.getAttribute('style').split(';').filter(d => d.trim() && !BG.test(d)).join(';'));
          node.classList.remove('dpb-has-image', 'dpb-col-image');
          changed();
          unpick();
          return;
        } else if (b.dataset.pUnlink !== undefined) {
          node.replaceWith(...node.childNodes);
          unpick(); changed();
          return;
        } else if (b.dataset.pDelete !== undefined) {
          const gone = kind === 'image' && node.parentElement?.tagName === 'PICTURE' ? node.parentElement : node;
          unpick();
          gone.remove();
          changed();
          return;
        } else return;
        changed();
        drawPicked();
      });
    }

    // Address from the title until it is edited by hand
    const title = $('[data-title]', editorForm);
    const slug = $('[data-slug]', editorForm);
    let slugTouched = slug.value.length > 0;
    slug.addEventListener('input', () => { slugTouched = true; });
    title.addEventListener('input', debounce(async () => {
      if (slugTouched || !title.value.trim()) return;
      try { slug.value = (await api('slug', { text: title.value, id: Number(editorForm.dataset.postId), type: editorForm.dataset.type })).slug; analyze(); } catch { /* typed by hand later */ }
    }, 400));

    // Search preview and checks
    const seo = $('[data-seo]', editorForm);
    const field = name => editorForm.elements[name];
    const counter = (id, ideal) => {
      const input = document.getElementById(id);
      const out = $(`[data-count-for="${id}"]`, editorForm);
      if (!input || !out) return;
      const update = () => { const n = input.value.length; out.textContent = `${n} characters (${ideal})`; out.className = n === 0 ? 'muted' : (n > ideal.split('–')[1] ? 'warn-text' : 'muted'); };
      input.addEventListener('input', update); update();
    };
    counter('f-seo_title', '30–60');
    counter('f-seo_description', '120–155');
    const textOf = html => { const d = document.createElement('div'); d.innerHTML = html; return d.textContent.replace(/\s+/g, ' ').trim(); };
    function snippet() {
      const t = field('seo_title').value || title.value || 'Title';
      const d = field('seo_description').value || field('excerpt')?.value || textOf(source.value).slice(0, 155);
      $('[data-snippet-title]', seo).textContent = t.length > 60 ? t.slice(0, 59) + '…' : t;
      $('[data-snippet-desc]', seo).textContent = d.length > 158 ? d.slice(0, 157) + '…' : d;
      $('[data-snippet-url]', seo).textContent = `${window.DP.siteUrl.replace(/^https?:\/\//, '')} › ${slug.value}`;
    }
    const analyze = debounce(async () => {
      // Types without search settings (testimonials) have nothing to check.
      if (!seo) return;
      snippet();
      try {
        const data = await api('seo.analyze', {
          title: title.value, slug: slug.value, content: sourceMode || editorForm.dataset.mode === 'builder' ? source.value : tidy(area.innerHTML),
          seo_title: field('seo_title').value, seo_description: field('seo_description').value, focus_keyword: field('focus_keyword').value,
          featured_media_id: Number(field('featured_media_id').value)
        });
        const list = $('[data-seo-checks]', seo);
        list.innerHTML = data.checks.map(c => `<li class="${esc(c.status)}">${esc(c.message)}</li>`).join('');
        const good = data.checks.filter(c => c.status === 'good').length;
        $('[data-seo-score]', seo).textContent = `${good} of ${data.checks.length} checks pass`;
        const r = data.reading;
        const reading = $('[data-reading]', editorForm);
        $('[data-words]', reading).textContent = r.words;
        $('[data-minutes]', reading).textContent = r.minutes;
        if ($('[data-analysis-source]', reading).textContent.indexOf('AI') < 0) $('[data-level]', reading).textContent = r.level || '–';
      } catch { /* the checks come back on the next edit */ }
    }, 700);
    ['seo_title', 'seo_description', 'focus_keyword', 'excerpt'].forEach(n => field(n)?.addEventListener('input', analyze));
    field('featured_media_id')?.addEventListener('change', analyze);
    analyze();

    $('[data-ai-analyze]', editorForm)?.addEventListener('click', async e => {
      const b = e.currentTarget;
      b.disabled = true; b.textContent = 'Analysing…';
      try {
        const r = await api('post.analyze', { id: Number(editorForm.dataset.postId) });
        const box = $('[data-ai-result]', editorForm);
        box.hidden = false;
        box.innerHTML = `<p><strong>${esc(r.readingLevel)}</strong> · grade ${esc(r.gradeLevel)} · ${esc(r.readingMinutes)} min</p>
          <p><strong>Audience:</strong> ${esc(r.audience)}</p><p>${esc(r.summary)}</p>
          ${r.improvements?.length ? `<p><strong>Could be better:</strong></p><ul>${r.improvements.map(i => `<li>${esc(i)}</li>`).join('')}</ul>` : ''}
          <p class="muted small">Suggested: “${esc(r.seoTitle)}” · ${esc(r.focusKeyword)}</p>
          <button type="button" class="btn small" data-use-seo>Use the suggested title, description and keyword</button>`;
        $('[data-level]', editorForm).textContent = r.readingLevel;
        $('[data-minutes]', editorForm).textContent = r.readingMinutes;
        $('[data-analysis-source]', editorForm).textContent = 'Analysed by the AI';
        $('[data-use-seo]', box).addEventListener('click', () => {
          field('seo_title').value = r.seoTitle; field('seo_description').value = r.seoDescription; field('focus_keyword').value = r.focusKeyword;
          const tags = field('tags');
          if (tags && r.suggestedTags?.length) {
            const have = tags.value.split(',').map(s => s.trim().toLowerCase()).filter(Boolean);
            tags.value = [...have, ...r.suggestedTags.map(t => t.toLowerCase()).filter(t => !have.includes(t))].join(', ');
            tags.dispatchEvent(new Event('change'));
          }
          ['seo_title', 'seo_description'].forEach(n => field(n).dispatchEvent(new Event('input')));
          toast('Filled in. Save to keep it.');
        });
      } catch (err) { toast(err.message, 'bad'); }
      b.disabled = false; b.textContent = 'Analyse with AI';
    });
  }

  // ------------------------------------------------------------ the media library

  const lib = $('[data-media-library]');
  if (lib) {
    const grid = $('[data-media-grid]', lib);
    const detail = $('[data-media-detail]', lib);
    const status = $('[data-upload-status]', lib);
    const usageDialog = $('#usage-dialog');
    const nameInput = $('[data-f-name]', detail);
    const usesBtn = $('[data-detail-uses]', detail);
    let current = null, items = [];
    const uses = {}; // id -> how many places use it
    const kb = n => n > 1048576 ? `${(n / 1048576).toFixed(1)} MB` : `${Math.round(n / 1024)} KB`;
    const plural = (n, one, many = one + 's') => `${n} ${n === 1 ? one : many}`;
    const svg = d => `<svg class="ico" viewBox="0 0 24 24" aria-hidden="true">${d}</svg>`;
    const ICON = {
      info: svg('<circle cx="12" cy="12" r="9"/><path d="M12 11v6M12 7.6v.2"/>'),
      trash: svg('<path d="M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3"/>'),
      link: svg('<path d="M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1"/>')
    };
    const byId = id => items.find(m => m.id === Number(id));

    // ---- tiles or details (the choice is remembered in this browser)
    const viewButtons = $$('[data-view]', lib);
    function setView(v) {
      const list = v === 'details';
      grid.classList.toggle('is-list', list);
      viewButtons.forEach(b => b.setAttribute('aria-pressed', String(b.dataset.view === (list ? 'details' : 'tiles'))));
      try { localStorage.setItem('dp.mediaView', list ? 'details' : 'tiles'); } catch { /* private window */ }
    }
    viewButtons.forEach(b => b.addEventListener('click', () => setView(b.dataset.view)));
    try { setView(localStorage.getItem('dp.mediaView') || 'tiles'); } catch { setView('tiles'); }

    function itemHtml(m) {
      const img = m.mime.startsWith('image/') ? `<img src="${esc(m.thumb)}" alt="" loading="lazy">` : `<span class="file-icon">${esc(m.format.toUpperCase())}</span>`;
      const dims = m.width ? `${m.width}×${m.height} · ` : '';
      return `<button type="button" class="mitem-main" data-act="select" aria-pressed="${current?.id === m.id}">
          <span class="mitem-img">${img}</span>
          <span class="mitem-text">
            <span class="mitem-name">${esc(m.name)}</span>
            <span class="mitem-alt">${esc(m.alt || m.title)}</span>
            <span class="mitem-meta">${dims}${esc(m.format.toUpperCase())} · ${kb(m.bytes)} · ${esc(m.created)}</span>
          </span>
        </button>
        ${m.alt ? '' : '<em class="no-alt" title="No alternative text">!</em>'}
        <button type="button" class="mitem-uses" data-act="uses" title="Where it is used">${ICON.link}<span data-n>…</span><span class="mitem-uses-label"></span></button>
        <span class="mitem-acts">
          <button type="button" class="ico-btn" data-act="info" title="Details" aria-label="Details of ${esc(m.name)}">${ICON.info}</button>
          <button type="button" class="ico-btn danger" data-act="delete" title="Delete" aria-label="Delete ${esc(m.name)}">${ICON.trash}</button>
        </span>`;
    }

    function paintUses(id) {
      const n = uses[id];
      const el = $(`.mitem[data-id="${id}"] .mitem-uses`, grid);
      if (el && n !== undefined) {
        $('[data-n]', el).textContent = n;
        $('.mitem-uses-label', el).textContent = n === 1 ? ' place' : ' places';
        el.classList.toggle('has', n > 0);
        el.title = n ? `Used in ${plural(n, 'place')}: see where` : 'Not used on any page or in settings';
      }
      if (usesBtn && current?.id === id && n !== undefined) {
        usesBtn.hidden = false;
        usesBtn.innerHTML = `${ICON.link} ${n ? `Used in ${plural(n, 'place')}` : 'Not used anywhere'}`;
      }
    }

    async function loadUses(ids) {
      if (!ids.length) return;
      try {
        const data = await api('media.uses', undefined, `&ids=${ids.join(',')}`);
        for (const [id, n] of Object.entries(data.counts)) uses[id] = Number(n);
        ids.forEach(paintUses);
      } catch { /* the counters stay as they are */ }
    }

    // The library loads as it scrolls, five rows at a time; a new search, tag, switch or upload starts it again.
    const libGrid = scrollGrid(grid, {
      fetch: (p, n) => api('media.list', undefined, `&page=${p}&perPage=${n}&q=${encodeURIComponent($('[data-media-search]', lib).value)}&tag=${encodeURIComponent($('[data-media-tag]', lib).value)}${unusedQs(lib)}`),
      render: m => {
        const el = document.createElement('div');
        el.className = 'mitem' + (current?.id === m.id ? ' selected' : '');
        el.dataset.id = m.id;
        el.innerHTML = itemHtml(m);
        return el;
      },
      empty: () => unusedOn(lib) ? 'Nothing here that is not used somewhere.' : 'Nothing found.',
      after: (block, p) => {
        items = p === 1 ? block.slice() : items.concat(block);
        block.forEach(m => paintUses(m.id));
        loadUses(block.map(m => m.id));
      }
    });
    function load() { libGrid.reset(); }

    // One item changed (saved, renamed, described): its tile is redrawn where it is, without losing the scroll.
    function refreshTile(m) {
      const i = items.findIndex(x => x.id === m.id);
      if (i >= 0) items[i] = m;
      const el = $(`.mitem[data-id="${m.id}"]`, grid);
      if (el) { el.innerHTML = itemHtml(m); paintUses(m.id); }
      markSelected();
    }

    function markSelected() {
      $$('.mitem', grid).forEach(t => {
        const on = current?.id === Number(t.dataset.id);
        t.classList.toggle('selected', on);
        $('.mitem-main', t)?.setAttribute('aria-pressed', String(on));
      });
    }

    function show(m, scroll = true) {
      current = m;
      detail.hidden = false;
      $('[data-detail-preview]', detail).innerHTML = m.mime.startsWith('image/') ? `<img src="${esc(m.url)}" alt="">` : `<a href="${esc(m.url)}" target="_blank">${esc(m.name)}</a>`;
      const saved = m.sourceBytes ? Math.max(0, Math.round((1 - m.bytes / m.sourceBytes) * 100)) : 0;
      $('[data-detail-info]', detail).textContent = `Uploaded as ${m.originalName} · ${m.width}×${m.height} · ${m.format.toUpperCase()} ${kb(m.bytes)} (uploaded ${kb(m.sourceBytes)}${saved ? `, ${saved}% smaller` : ''}) · ${plural(m.variants, 'file')} · ${m.created}${m.describedBy === 'ai' ? ' · described by the AI' : ''}`;
      for (const input of $$('[data-f]', detail)) input.value = input.dataset.f === 'tags' ? (m.tags || []).join(', ') : (m[input.dataset.f] ?? '');
      if (nameInput) nameInput.value = m.stem;
      const ext = $('[data-name-ext]', detail);
      if (ext) ext.textContent = String(m.name).startsWith(m.stem) ? String(m.name).slice(String(m.stem).length) : '';
      if (usesBtn) usesBtn.hidden = true;
      paintUses(m.id);
      markSelected();
      if (scroll) detail.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
    }

    async function remove(m) {
      const n = uses[m.id];
      if (!confirm(`Delete ${m.name} and all its sizes?` + (n ? ` It is used in ${plural(n, 'place')}, which will lose it.` : ''))) return;
      try {
        await api('media.delete', { id: m.id });
        if (current?.id === m.id) { detail.hidden = true; current = null; }
        toast('Deleted.');
        items = items.filter(x => x.id !== m.id);
        $(`.mitem[data-id="${m.id}"]`, grid)?.remove();
      } catch (err) { toast(err.message, 'bad'); }
    }

    // One listener for every item: select, details, delete, where it is used.
    grid.addEventListener('click', e => {
      const b = e.target.closest('[data-act]');
      const m = b && byId(b.closest('.mitem')?.dataset.id);
      if (!m) return;
      if (b.dataset.act === 'select' || b.dataset.act === 'info') show(m);
      else if (b.dataset.act === 'delete') remove(m);
      else if (b.dataset.act === 'uses') openUsage(m);
    });

    // ---- where an item is used: open the page, or put another image in its place on that page
    let usageItem = null;
    async function openUsage(m) {
      if (!usageDialog) return;
      usageItem = m;
      const head = $('[data-usage-head]', usageDialog), body = $('[data-usage-body]', usageDialog);
      head.innerHTML = `${m.mime.startsWith('image/') ? `<img src="${esc(m.thumb)}" alt="">` : ''}<div><strong>${esc(m.name)}</strong><br><span class="muted small">${esc(m.alt || m.title)}</span></div>`;
      body.innerHTML = '<p class="muted">Looking through the pages…</p>';
      if (!usageDialog.open) usageDialog.showModal();
      try {
        const u = await api('media.usage', undefined, `&id=${m.id}`);
        uses[m.id] = u.total;
        paintUses(m.id);
        if (!u.posts.length && !u.settings.length) { body.innerHTML = '<p>No page, post or setting uses it.</p>'; return; }
        const cap = s => s ? s[0].toUpperCase() + s.slice(1) : '';
        let html = '';
        if (u.posts.length) {
          html += '<ul class="usage-list">' + u.posts.map(p => `<li>
              <div class="usage-what"><a class="usage-title" href="edit.cfm?id=${p.id}">${esc(p.title)}</a>
                <span class="muted small">${esc(cap(p.type))} · ${esc(cap(p.status))}</span></div>
              <span class="usage-count">${plural(p.count, 'time')}${p.featured ? ' <span class="muted small">(featured image included)</span>' : ''}</span>
              <div class="usage-acts">
                <a class="btn small" href="edit.cfm?id=${p.id}">Edit</a>
                ${p.path ? `<a class="btn small ghost" href="${esc((window.DP.siteUrl || '') + p.path)}" target="_blank" rel="noopener">View</a>` : ''}
                <button type="button" class="btn small" data-swap="${p.id}" data-title="${esc(p.title)}" data-count="${p.count}">Swap image…</button>
              </div></li>`).join('') + '</ul>';
        }
        if (u.settings.length) {
          html += '<h3>Site settings</h3><ul class="usage-list">' + u.settings.map(s => `<li><div class="usage-what">${esc(s.label)}</div><div class="usage-acts"><a class="btn small" href="${esc(s.link)}">Open</a></div></li>`).join('') + '</ul>';
        }
        body.innerHTML = html;
      } catch (err) { body.innerHTML = `<p class="err">${esc(err.message)}</p>`; }
    }
    if (usageDialog) {
      $('[data-usage-close]', usageDialog).addEventListener('click', () => usageDialog.close());
      $('[data-usage-body]', usageDialog).addEventListener('click', async e => {
        const b = e.target.closest('[data-swap]');
        if (!b || !usageItem) return;
        const from = usageItem;
        const to = await pickImage();
        if (!to || to.id === from.id) return;
        const n = Number(b.dataset.count);
        if (!confirm(`Put “${to.alt || to.title || to.name}” in place of this image ${n === 1 ? 'where it appears' : `in all ${n} places it appears`} on “${b.dataset.title}”? The page is saved with the change.`)) return;
        b.disabled = true; b.textContent = 'Swapping…';
        try {
          const r = await api('media.swap', { postId: Number(b.dataset.swap), from: from.id, to: to.id });
          toast(`Swapped in ${plural(r.replaced, 'place')} on ${b.dataset.title}.` + (r.left ? ` ${r.left} could not be changed.` : ''), r.left ? 'bad' : 'good');
          delete uses[to.id];
          await openUsage(from);
          loadUses(items.map(m => m.id));
        } catch (err) { toast(err.message, 'bad'); b.disabled = false; b.textContent = 'Swap image…'; }
      });
    }
    usesBtn?.addEventListener('click', () => { if (current) openUsage(current); });

    $('[data-detail-save]', detail).addEventListener('click', async e => {
      const btn = e.currentTarget;
      const body = { id: current.id };
      for (const input of $$('[data-f]', detail)) body[input.dataset.f] = input.value;
      const wanted = nameInput ? slugify(nameInput.value) : current.stem;
      if (!wanted) { toast('Give the file a name with some letters or numbers.', 'bad'); nameInput.focus(); return; }
      btn.disabled = true;
      try {
        let note = '';
        if (wanted !== current.stem) {
          btn.textContent = 'Renaming…';
          const r = await api('media.rename', { id: current.id, name: wanted });
          if (r.changed) {
            note = ` Renamed to ${r.stem}${r.stem !== wanted ? ` (${wanted} was taken)` : ''}` + (r.posts ? `, and updated ${plural(r.posts, 'page')} that show it.` : '.');
          }
        }
        btn.textContent = 'Saving…';
        show(await api('media.update', body), false);
        toast('Saved.' + note);
        refreshTile(current);
      } catch (err) { toast(err.message, 'bad'); }
      btn.disabled = false; btn.textContent = 'Save';
    });
    $('[data-detail-describe]', detail)?.addEventListener('click', async e => {
      const b = e.currentTarget; b.disabled = true; b.textContent = 'Looking…';
      try { show(await api('media.describe', { id: current.id })); toast('Described and tagged.'); refreshTile(current); } catch (err) { toast(err.message, 'bad'); }
      b.disabled = false; b.textContent = 'Describe with AI';
    });
    $('[data-detail-copy]', detail).addEventListener('click', async () => {
      await navigator.clipboard.writeText(window.DP.siteUrl + current.url);
      toast('Address copied.');
    });
    $('[data-detail-delete]', detail).addEventListener('click', () => { if (current) remove(current); });

    async function receive(files) {
      if (!files.length) return;
      const entries = await askUpload(files);
      if (!entries) return;
      try {
        const res = await uploadEach(entries, (i, n, e) => {
          status.textContent = `Uploading ${n > 1 ? `${i + 1} of ${n}` : 'the file'}, converting${e.from ? ' and copying its details' : (lib.dataset.ai === '1' ? ' and describing' : '')}…`;
        });
        const bad = res.filter(i => i.error);
        status.textContent = `${res.length - bad.length} added. ${renamedNote(entries, res)}` + (bad.length ? ' ' + bad.map(b => `${b.name}: ${b.error}`).join(' ') : '');
        load();
      } catch (err) { status.textContent = err.message; }
    }
    $('[data-media-upload]', lib).addEventListener('change', e => { receive([...e.target.files]); e.target.value = ''; });
    const zone = $('[data-dropzone]', lib);
    ['dragenter', 'dragover'].forEach(ev => zone.addEventListener(ev, e => { e.preventDefault(); zone.classList.add('over'); }));
    ['dragleave', 'drop'].forEach(ev => zone.addEventListener(ev, e => { e.preventDefault(); zone.classList.remove('over'); }));
    zone.addEventListener('drop', e => receive([...e.dataTransfer.files]));
    $('[data-media-search]', lib).addEventListener('input', debounce(load, 300));
    $('[data-media-tag]', lib).addEventListener('change', load);
    $('[data-unused]', lib)?.addEventListener('change', load);
    load();
  }

  // ------------------------------------------------------------ the form builder

  const builder = $('[data-form-builder]');
  if (builder) {
    const json = $('[data-fields-json]', builder);
    const list = $('[data-fb-list]', builder);
    let fields = [];
    try { fields = JSON.parse(json.value) || []; } catch { fields = []; }
    const save = () => { json.value = JSON.stringify(fields); };
    const withOptions = t => ['select', 'radio', 'checkboxes'].includes(t);

    function draw() {
      list.innerHTML = '';
      fields.forEach((f, i) => {
        const row = document.createElement('div');
        row.className = 'fb-row';
        row.innerHTML = `
          <div class="fb-head"><strong>${esc(f.label || '(no label)')}</strong><span class="badge">${esc(f.type)}</span>
            <span class="spacer"></span>
            <button type="button" class="btn small ghost" data-up ${i === 0 ? 'disabled' : ''} aria-label="Move up">↑</button>
            <button type="button" class="btn small ghost" data-down ${i === fields.length - 1 ? 'disabled' : ''} aria-label="Move down">↓</button>
            <button type="button" class="btn small ghost danger" data-remove>Remove</button></div>
          <div class="grid-3">
            <label>Label<input data-k="label" value="${esc(f.label)}"></label>
            <label>Name<input data-k="name" value="${esc(f.name)}" placeholder="from the label"></label>
            <label>Type<select data-k="type">${['text', 'email', 'tel', 'url', 'number', 'date', 'textarea', 'select', 'radio', 'checkboxes', 'checkbox', 'hidden'].map(t => `<option${t === f.type ? ' selected' : ''}>${t}</option>`).join('')}</select></label>
            <label>Placeholder<input data-k="placeholder" value="${esc(f.placeholder)}"></label>
            <label>Help text<input data-k="help" value="${esc(f.help)}"></label>
            <label>Width<select data-k="width"><option value="full"${f.width !== 'half' ? ' selected' : ''}>Full</option><option value="half"${f.width === 'half' ? ' selected' : ''}>Half</option></select></label>
          </div>
          ${withOptions(f.type) ? `<label>Options, one per line<textarea data-k="options" rows="3">${esc((f.options || []).join('\n'))}</textarea></label>` : ''}
          ${f.type === 'hidden' ? `<label>Value<input data-k="value" value="${esc(f.value)}"></label>` : ''}
          <label class="choice"><input type="checkbox" data-k="required" ${f.required ? 'checked' : ''}> Required</label>`;
        $$('[data-k]', row).forEach(input => {
          const k = input.dataset.k;
          input.addEventListener(input.tagName === 'SELECT' || input.type === 'checkbox' ? 'change' : 'input', () => {
            f[k] = input.type === 'checkbox' ? input.checked : (k === 'options' ? input.value.split('\n').map(s => s.trim()).filter(Boolean) : input.value);
            save();
            if (k === 'type') draw();
            if (k === 'label') $('.fb-head strong', row).textContent = f.label || '(no label)';
          });
        });
        $('[data-up]', row).addEventListener('click', () => { [fields[i - 1], fields[i]] = [fields[i], fields[i - 1]]; save(); draw(); });
        $('[data-down]', row).addEventListener('click', () => { [fields[i + 1], fields[i]] = [fields[i], fields[i + 1]]; save(); draw(); });
        $('[data-remove]', row).addEventListener('click', () => { fields.splice(i, 1); save(); draw(); });
        list.append(row);
      });
      if (!fields.length) list.innerHTML = '<p class="muted">No fields yet.</p>';
    }
    $('[data-fb-add]', builder).addEventListener('click', () => {
      const type = $('[data-fb-type]', builder).value;
      fields.push({ type, label: type === 'email' ? 'Email' : '', name: '', required: false, width: 'full', options: withOptions(type) ? ['Option 1', 'Option 2'] : [] });
      save(); draw();
      $$('.fb-row input[data-k=label]', list).pop()?.focus();
    });
    builder.addEventListener('submit', save);
    draw();
  }

  // ------------------------------------------------------------ tag editor

  // A hidden input holding "a, b, c" becomes chips: type and press Enter or a comma, pick a suggestion, Backspace
  // removes the last, × removes one. Setting the input's value and sending it a change event redraws the chips.
  $$('[data-tag-editor]').forEach((box, n) => {
    const input = $('input[type=hidden]', box);
    const suggestions = JSON.parse(box.dataset.suggestions || '[]');
    const typing = document.createElement('input');
    typing.type = 'text';
    typing.id = box.dataset.inputId || `tag-input-${n}`;
    typing.setAttribute('aria-label', box.dataset.label || 'Add a tag');
    typing.placeholder = box.dataset.placeholder || 'Add a tag';
    typing.autocomplete = 'off';
    typing.setAttribute('role', 'combobox');
    typing.setAttribute('aria-expanded', 'false');
    typing.setAttribute('aria-autocomplete', 'list');
    const list = document.createElement('ul');
    list.className = 'tag-suggest';
    list.id = `${typing.id}-list`;
    list.setAttribute('role', 'listbox');
    list.hidden = true;
    typing.setAttribute('aria-controls', list.id);
    let tags = [];
    let active = -1;
    const read = () => { tags = input.value.split(',').map(s => s.trim()).filter(Boolean).filter((t, i, a) => a.findIndex(x => x.toLowerCase() === t.toLowerCase()) === i); };
    const write = () => { input.value = tags.join(', '); input.dispatchEvent(new Event('input', { bubbles: true })); };
    function draw() {
      $$('.tag-chip', box).forEach(c => c.remove());
      for (const t of tags) {
        const chip = document.createElement('span');
        chip.className = 'tag-chip';
        chip.innerHTML = `<span>${esc(t)}</span><button type="button" aria-label="Remove ${esc(t)}">×</button>`;
        $('button', chip).addEventListener('click', () => { tags = tags.filter(x => x !== t); write(); draw(); typing.focus(); });
        box.insertBefore(chip, typing);
      }
    }
    function add(text) {
      for (const part of String(text).split(',')) {
        const t = part.trim().replace(/\s+/g, ' ').slice(0, 60);
        if (t && !tags.some(x => x.toLowerCase() === t.toLowerCase())) tags.push(t);
      }
      typing.value = '';
      write(); draw(); suggest();
    }
    function suggest() {
      const q = typing.value.trim().toLowerCase();
      const matches = suggestions.filter(s => !tags.some(t => t.toLowerCase() === s.toLowerCase()) && (!q || s.toLowerCase().includes(q))).slice(0, 8);
      active = -1;
      list.innerHTML = matches.map((m, i) => `<li role="option" id="${list.id}-${i}" data-value="${esc(m)}">${esc(m)}</li>`).join('')
        + (q && !suggestions.some(s => s.toLowerCase() === q) && !tags.some(t => t.toLowerCase() === q) ? `<li role="option" id="${list.id}-new" data-value="${esc(typing.value.trim())}" class="tag-new">Add “${esc(typing.value.trim())}”</li>` : '');
      list.hidden = !list.children.length || document.activeElement !== typing;
      typing.setAttribute('aria-expanded', String(!list.hidden));
    }
    function highlight(i) {
      const items = [...list.children];
      if (!items.length) return;
      active = (i + items.length) % items.length;
      items.forEach((li, j) => li.setAttribute('aria-selected', String(j === active)));
      typing.setAttribute('aria-activedescendant', items[active].id);
      items[active].scrollIntoView({ block: 'nearest' });
    }
    typing.addEventListener('keydown', e => {
      if (e.key === 'Enter' || e.key === ',' || (e.key === 'Tab' && typing.value.trim())) {
        if (e.key === 'Enter' || e.key === ',' || typing.value.trim()) e.preventDefault();
        const pick = active >= 0 ? list.children[active]?.dataset.value : typing.value;
        if (pick) add(pick);
      } else if (e.key === 'Backspace' && !typing.value && tags.length) { tags.pop(); write(); draw(); suggest(); }
      else if (e.key === 'ArrowDown') { e.preventDefault(); if (list.hidden) suggest(); highlight(active + 1); }
      else if (e.key === 'ArrowUp') { e.preventDefault(); highlight(active - 1); }
      else if (e.key === 'Escape') { list.hidden = true; typing.setAttribute('aria-expanded', 'false'); }
    });
    typing.addEventListener('input', suggest);
    typing.addEventListener('focus', suggest);
    typing.addEventListener('blur', () => setTimeout(() => { if (typing.value.trim()) add(typing.value); list.hidden = true; typing.setAttribute('aria-expanded', 'false'); }, 150));
    typing.addEventListener('paste', e => { const t = e.clipboardData.getData('text'); if (t.includes(',')) { e.preventDefault(); add(t); } });
    list.addEventListener('mousedown', e => { e.preventDefault(); const li = e.target.closest('li'); if (li) add(li.dataset.value); });
    box.addEventListener('click', e => { if (e.target === box) typing.focus(); });
    input.addEventListener('change', () => { read(); draw(); });
    box.append(typing, list);
    read(); draw();
  });

  // ------------------------------------------------------------ menus

  // Each menu is edited as a flat list with depths (how far each item is indented); it is saved as a tree.
  const menus = $('[data-menus]');
  if (menus) {
    const sources = JSON.parse($('[data-menu-sources]', menus).textContent);
    const MAX_DEPTH = 2;
    const panels = $$('[data-menu]', menus);
    const state = {};
    const flatten = (items, depth = 0, out = []) => {
      for (const it of items || []) {
        out.push({ label: it.label || '', url: it.url || '', postId: Number(it.postId) || 0, termId: Number(it.termId) || 0, newTab: !!it.newTab, depth, open: false });
        flatten(it.children, depth + 1, out);
      }
      return out;
    };
    const toTree = flat => {
      const top = [];
      const stack = [];
      for (const it of flat) {
        const node = { label: it.label, newTab: it.newTab, children: [] };
        if (it.postId) node.postId = it.postId; else if (it.termId) node.termId = it.termId; else node.url = it.url;
        while (stack.length > it.depth) stack.pop();
        (stack.length ? stack[stack.length - 1].children : top).push(node);
        stack.push(node);
      }
      return top;
    };
    const kindOf = it => it.postId ? ({ page: 'Page', portfolio: 'Project' }[(sources.pages.find(p => p.id === it.postId) || {}).type] || 'Post') : it.termId ? ((sources.categories.find(c => c.id === it.termId) || {}).tax === 'portfolio-category' ? 'Portfolio category' : 'Category') : 'Link';
    const targetOf = it => it.postId ? (sources.pages.find(p => p.id === it.postId) || {}).title || 'deleted' : it.termId ? (sources.categories.find(c => c.id === it.termId) || {}).title || 'deleted' : it.url;
    // A block: an item and the items under it.
    const blockEnd = (items, i) => { let j = i + 1; while (j < items.length && items[j].depth > items[i].depth) j++; return j; };
    const fixDepths = items => { items.forEach((it, i) => { it.depth = Math.max(0, Math.min(it.depth, i === 0 ? 0 : items[i - 1].depth + 1, MAX_DEPTH)); }); };

    panels.forEach(panel => {
      const loc = panel.dataset.menu;
      const json = $('[data-menu-json]', panel);
      let parsed = [];
      try { parsed = JSON.parse(json.value) || []; } catch { parsed = []; }
      state[loc] = { items: flatten(parsed), panel, json };
      draw(loc);
    });

    let current = panels[0]?.dataset.menu;
    const tabs = $('[data-menu-tabs]', menus);
    function showMenu(loc) {
      current = loc;
      panels.forEach(p => { p.hidden = p.dataset.menu !== loc; });
      $$('[data-menu-tab]', tabs).forEach(b => b.setAttribute('aria-selected', String(b.dataset.menuTab === loc)));
    }
    tabs?.addEventListener('click', e => { const b = e.target.closest('[data-menu-tab]'); if (b) showMenu(b.dataset.menuTab); });
    showMenu(current);

    function save(loc) { const s = state[loc]; s.json.value = JSON.stringify(toTree(s.items)); }

    function draw(loc) {
      const s = state[loc];
      const ol = $('[data-menu-items]', s.panel);
      fixDepths(s.items);
      save(loc);
      const count = $(`[data-menu-tab="${loc}"] [data-count]`, menus);
      if (count) count.textContent = s.items.length;
      if (!s.items.length) { ol.innerHTML = '<li class="mt-empty muted">This menu is empty. Add pages, posts, categories or links from the left.</li>'; return; }
      ol.innerHTML = s.items.map((it, i) => `
        <li class="mt-item${it.open ? ' is-open' : ''}" data-i="${i}" style="--depth:${it.depth}">
          <div class="mt-row" draggable="true">
            <span class="mt-grip" aria-hidden="true">⠿</span>
            <span class="mt-label">${esc(it.label || '(no label)')}</span>
            <span class="mt-kind">${it.depth ? 'sub-item · ' : ''}${esc(kindOf(it))}</span>
            <button type="button" class="btn small ghost mt-toggle" data-toggle aria-expanded="${it.open}" aria-label="Edit ${esc(it.label)}">${it.open ? '▴' : '▾'}</button>
          </div>
          <div class="mt-edit"${it.open ? '' : ' hidden'}>
            <div class="grid-2">
              <div class="field"><label for="mt-${loc}-${i}-label">Label</label><input id="mt-${loc}-${i}-label" value="${esc(it.label)}" data-k="label"></div>
              ${it.postId || it.termId ? `<div class="field"><label for="mt-${loc}-${i}-to">Goes to</label><input id="mt-${loc}-${i}-to" value="${esc(kindOf(it) + ': ' + targetOf(it))}" disabled></div>` : `<div class="field"><label for="mt-${loc}-${i}-url">Address</label><input id="mt-${loc}-${i}-url" value="${esc(it.url)}" placeholder="/page/ or https://…" data-k="url"></div>`}
            </div>
            <div class="row wrap">
              <label class="choice small"><input type="checkbox" data-k="newTab"${it.newTab ? ' checked' : ''}> Open in a new tab</label>
              <span class="spacer"></span>
              <button type="button" class="btn small" data-move="up" title="Move up"${i === 0 ? ' disabled' : ''}>↑</button>
              <button type="button" class="btn small" data-move="down" title="Move down"${blockEnd(s.items, i) >= s.items.length ? ' disabled' : ''}>↓</button>
              <button type="button" class="btn small" data-move="out" title="Move out (less indented)"${it.depth === 0 ? ' disabled' : ''}>←</button>
              <button type="button" class="btn small" data-move="in" title="Make it a sub-item of the one above"${i === 0 || it.depth > s.items[i - 1].depth || it.depth >= MAX_DEPTH ? ' disabled' : ''}>→</button>
              <button type="button" class="btn small danger" data-remove>Remove</button>
            </div>
          </div>
        </li>`).join('');
    }

    // Moves the block starting at from to before to (an index in the list as it is), at depth.
    function moveBlock(items, from, to, depth) {
      const end = blockEnd(items, from);
      if (to > from && to < end) to = from;
      const block = items.splice(from, end - from);
      const shift = depth - block[0].depth;
      block.forEach(b => { b.depth = Math.max(0, b.depth + shift); });
      const at = to > from ? to - block.length : to;
      items.splice(at, 0, ...block);
      return at;
    }

    menus.addEventListener('click', e => {
      const li = e.target.closest('.mt-item');
      if (!li) return;
      const loc = li.closest('[data-menu]').dataset.menu;
      const s = state[loc];
      const i = Number(li.dataset.i);
      const it = s.items[i];
      const b = e.target.closest('button');
      if (e.target.closest('.mt-row') && (!b || b.dataset.toggle !== undefined)) {
        it.open = !it.open;
        draw(loc);
        if (it.open) $(`[data-i="${i}"] [data-k=label]`, s.panel)?.focus();
        return;
      }
      if (!b) return;
      let at = i;
      if (b.dataset.remove !== undefined) {
        const end = blockEnd(s.items, i);
        if (end - i > 1 && !confirm(`Remove “${it.label}” and the ${end - i - 1} item(s) under it?`)) return;
        s.items.splice(i, end - i);
      } else if (b.dataset.move === 'up') {
        // Before the previous item at the same depth, or under the one above.
        let j = i - 1;
        while (j > 0 && s.items[j].depth > it.depth) j--;
        at = moveBlock(s.items, i, j, Math.min(it.depth, s.items[j].depth));
      } else if (b.dataset.move === 'down') {
        const end = blockEnd(s.items, i);
        at = moveBlock(s.items, i, blockEnd(s.items, end), it.depth);
      } else if (b.dataset.move === 'out' || b.dataset.move === 'in') {
        const end = blockEnd(s.items, i);
        for (let k = i; k < end; k++) s.items[k].depth += b.dataset.move === 'in' ? 1 : -1;
      }
      draw(loc);
      if (b.dataset.move) $(`[data-i="${at}"] [data-move="${b.dataset.move}"]`, s.panel)?.focus();
    });
    menus.addEventListener('input', e => {
      const li = e.target.closest('.mt-item');
      if (!li || !e.target.dataset.k) return;
      const loc = li.closest('[data-menu]').dataset.menu;
      const it = state[loc].items[Number(li.dataset.i)];
      it[e.target.dataset.k] = e.target.type === 'checkbox' ? e.target.checked : e.target.value;
      if (e.target.dataset.k === 'label') $('.mt-label', li).textContent = e.target.value || '(no label)';
      save(loc);
    });

    // Dragging: up and down for the place, left and right for how far it is indented.
    let drag = null;
    const indicator = document.createElement('li');
    indicator.className = 'mt-indicator';
    indicator.setAttribute('aria-hidden', 'true');
    menus.addEventListener('dragstart', e => {
      const li = e.target.closest?.('.mt-item');
      if (!li) return;
      const loc = li.closest('[data-menu]').dataset.menu;
      drag = { loc, from: Number(li.dataset.i) };
      e.dataTransfer.effectAllowed = 'move';
      e.dataTransfer.setData('text/plain', 'menu');
      const end = blockEnd(state[loc].items, drag.from);
      $$('.mt-item', state[loc].panel).forEach(n => { const k = Number(n.dataset.i); if (k >= drag.from && k < end) n.classList.add('is-dragging'); });
    });
    menus.addEventListener('dragend', () => { drag = null; indicator.remove(); $$('.mt-item.is-dragging', menus).forEach(n => n.classList.remove('is-dragging')); });
    menus.addEventListener('dragover', e => {
      if (!drag) return;
      const s = state[drag.loc];
      const ol = $('[data-menu-items]', s.panel);
      if (!ol.contains(e.target)) return;
      e.preventDefault();
      const end = blockEnd(s.items, drag.from);
      const rows = $$('.mt-item', ol).filter(n => { const k = Number(n.dataset.i); return k < drag.from || k >= end; });
      let to = s.items.length;
      let ref = null;
      for (const n of rows) { const r = n.getBoundingClientRect(); if (e.clientY < r.top + r.height / 2) { to = Number(n.dataset.i); ref = n; break; } }
      // The item just above the drop place limits the depth: at most one level under it.
      const above = rows.filter(n => Number(n.dataset.i) < to).pop();
      const maxDepth = above ? Math.min(MAX_DEPTH, s.items[Number(above.dataset.i)].depth + 1) : 0;
      const left = ol.getBoundingClientRect().left;
      const depth = Math.max(0, Math.min(maxDepth, Math.floor((e.clientX - left - 8) / 36)));
      drag.to = to;
      drag.depth = depth;
      indicator.style.setProperty('--depth', depth);
      if (ref) ol.insertBefore(indicator, ref); else ol.append(indicator);
    });
    menus.addEventListener('drop', e => {
      if (!drag || drag.to === undefined) return;
      e.preventDefault();
      const s = state[drag.loc];
      const loc = drag.loc;
      const at = moveBlock(s.items, drag.from, drag.to, drag.depth);
      drag = null;
      indicator.remove();
      draw(loc);
      $(`[data-i="${at}"]`, s.panel)?.classList.add('just-moved');
    });

    // Adding: tick pages, posts or categories (or type a link) and add them to the menu shown.
    const addPanel = $('[data-menu-add]', menus);
    const lists = {
      page: sources.pages.filter(p => p.type === 'page').map(p => ({ id: p.id, title: p.title })),
      post: sources.pages.filter(p => p.type === 'post').map(p => ({ id: p.id, title: p.title })),
      category: sources.categories.filter(c => c.tax === 'category'),
      project: sources.pages.filter(p => p.type === 'portfolio').map(p => ({ id: p.id, title: p.title })),
      'portfolio-category': sources.categories.filter(c => c.tax === 'portfolio-category'),
    };
    const menuName = () => $(`[data-menu-tab="${current}"] [data-name]`, menus)?.textContent || 'the menu';
    $$('[data-source-list]', addPanel).forEach(box => {
      const kind = box.dataset.sourceList;
      const ul = $('ul', box);
      const search = $('input[type=search]', box);
      const drawList = () => {
        const q = search.value.trim().toLowerCase();
        const items = lists[kind].filter(x => !q || x.title.toLowerCase().includes(q));
        ul.innerHTML = items.length ? items.map(x => `<li><label class="choice"><input type="checkbox" value="${x.id}"> ${esc(x.title)}</label></li>`).join('') : '<li class="muted small">Nothing here.</li>';
      };
      search.addEventListener('input', drawList);
      drawList();
      $('[data-add-selected]', box).addEventListener('click', () => {
        const picked = $$('input[type=checkbox]:checked', ul);
        if (!picked.length) { toast('Tick what to add first.', 'bad'); return; }
        for (const c of picked) {
          const x = lists[kind].find(y => y.id === Number(c.value));
          state[current].items.push(kind === 'category' || kind === 'portfolio-category'
            ? { label: x.title, termId: x.id, url: '', postId: 0, newTab: false, depth: 0 }
            : { label: x.title, postId: x.id, url: '', termId: 0, newTab: false, depth: 0 });
          c.checked = false;
        }
        draw(current);
        toast(`Added to ${menuName()}. Save to keep it.`);
      });
    });
    $('[data-add-link]', addPanel)?.addEventListener('click', () => {
      const label = $('[data-link-label]', addPanel);
      const address = $('[data-link-url]', addPanel);
      if (!label.value.trim() || !address.value.trim()) { toast('Enter the link text and its address.', 'bad'); return; }
      state[current].items.push({ label: label.value.trim(), url: address.value.trim(), postId: 0, termId: 0, newTab: false, depth: 0 });
      label.value = '';
      address.value = '';
      draw(current);
      toast(`Added to ${menuName()}. Save to keep it.`);
    });
  }

  // ------------------------------------------------------------ gallery, details and format fields of content types

  // A gallery: thumbnails to add from the library, remove and drag into order; the hidden field holds the ids.
  $$('[data-gallery-field]').forEach(box => {
    const input = $('input[type=hidden]', box);
    const thumbs = $('[data-gallery-thumbs]', box);
    const write = () => { input.value = $$('.gallery-thumb', thumbs).map(t => t.dataset.id).join(','); };
    const add = m => {
      if ($$('.gallery-thumb', thumbs).some(t => t.dataset.id === String(m.id))) return;
      const f = document.createElement('figure');
      f.className = 'gallery-thumb';
      f.draggable = true;
      f.dataset.id = m.id;
      f.innerHTML = `<img src="${esc(m.thumb)}" alt=""><button type="button" data-remove title="Remove">×</button>`;
      thumbs.append(f);
    };
    $('[data-gallery-add]', box).addEventListener('click', async () => {
      // The picker gives one image at a time; keep it open for the next until it is closed.
      for (let i = 0; i < 50; i++) {
        const m = await pickImage();
        if (!m) break;
        add(m);
        write();
      }
    });
    thumbs.addEventListener('click', e => { const b = e.target.closest('[data-remove]'); if (b) { b.closest('.gallery-thumb').remove(); write(); } });
    let dragged = null;
    thumbs.addEventListener('dragstart', e => { dragged = e.target.closest('.gallery-thumb'); e.dataTransfer.effectAllowed = 'move'; e.dataTransfer.setData('text/plain', 'g'); });
    thumbs.addEventListener('dragover', e => {
      if (!dragged) return;
      e.preventDefault();
      const over = e.target.closest('.gallery-thumb');
      if (!over || over === dragged) return;
      const r = over.getBoundingClientRect();
      thumbs.insertBefore(dragged, e.clientX < r.left + r.width / 2 ? over : over.nextSibling);
    });
    thumbs.addEventListener('dragend', () => { dragged = null; write(); });
  });

  // Details: label and value rows (Cabinets: Painted two tone), kept as JSON in the hidden field.
  $$('[data-fields-field]').forEach(box => {
    const input = $('input[type=hidden]', box);
    const rows = $('[data-fields-rows]', box);
    let list = [];
    try { list = JSON.parse(input.value) || []; } catch { list = []; }
    list = list.map(f => ({ label: f.label || f.LABEL || '', value: f.value || f.VALUE || '' }));
    const write = () => { input.value = JSON.stringify(list); };
    function draw() {
      rows.innerHTML = list.length ? '' : '<p class="muted small">No details yet.</p>';
      list.forEach((f, i) => {
        const row = document.createElement('div');
        row.className = 'detail-row';
        row.innerHTML = `<input value="${esc(f.label)}" placeholder="Label (Countertop)" aria-label="Label" data-k="label">
          <input value="${esc(f.value)}" placeholder="Value (Quartz), or an address" aria-label="Value" data-k="value">
          <button type="button" class="btn small ghost" data-move="-1" title="Move up"${i === 0 ? ' disabled' : ''}>↑</button>
          <button type="button" class="btn small ghost" data-move="1" title="Move down"${i === list.length - 1 ? ' disabled' : ''}>↓</button>
          <button type="button" class="btn small ghost danger" data-remove title="Remove">×</button>`;
        row.addEventListener('input', e => { f[e.target.dataset.k] = e.target.value; write(); });
        row.addEventListener('click', e => {
          const b = e.target.closest('button');
          if (!b) return;
          if (b.dataset.remove !== undefined) list.splice(i, 1);
          else { const j = i + Number(b.dataset.move); [list[i], list[j]] = [list[j], list[i]]; }
          write(); draw();
        });
        rows.append(row);
      });
    }
    $('[data-fields-add]', box).addEventListener('click', () => { list.push({ label: '', value: '' }); write(); draw(); $$('input', rows).at(-2)?.focus(); });
    draw();
  });

  // A post's format shows the fields that go with it (the quote's author, the video's address, the gallery).
  $$('[data-format-select]').forEach(sel => {
    const sync = () => $$('[data-show-format]').forEach(n => {
      const kinds = n.dataset.showFormat;
      if (kinds) n.hidden = !kinds.split(',').includes(sel.value);
    });
    sel.addEventListener('change', sync);
    sync();
  });

  // ------------------------------------------------------------ settings tests

  $('[data-ai-test]')?.addEventListener('click', async e => {
    const out = $('[data-ai-test-result]');
    out.textContent = 'Asking… (save first if you changed something)';
    try { const r = await api('ai.test', {}); out.textContent = r.ok ? `Works: ${r.model} answered “${r.message}”.` : `Failed: ${r.message}`; }
    catch (err) { out.textContent = err.message; }
  });
  $('[data-mail-test]')?.addEventListener('click', async () => {
    const out = $('[data-mail-test-result]');
    out.textContent = 'Sending…';
    try { const r = await api('mail.test', {}); out.textContent = r.message; } catch (err) { out.textContent = err.message; }
  });
  // ------------------------------------------------------------ Settings, AI
  // Fields show for the provider they belong to. For Claude, the models come from Anthropic's Models API (with the
  // key): each one's context, output limit, whether it reads images and which effort levels it takes.
  const aiBox = $('[data-ai-settings]');
  if (aiBox) {
    const provider = $('#f-provider', aiBox);
    const keyInput = $('#f-apiKey', aiBox);
    const modelSel = $('[data-claude-model]', aiBox);
    const visionSel = $('[data-claude-vision]', aiBox);
    const effortSel = $('[data-claude-effort]', aiBox);
    const effortField = $('[data-claude-effort-field]', aiBox);
    const effortHelp = $('[data-claude-effort-help]', aiBox);
    const info = $('[data-claude-model-info]', aiBox);
    const status = $('[data-claude-status]', aiBox);
    const levels = ['low', 'medium', 'high', 'xhigh', 'max'];
    let models = [];
    try { models = JSON.parse(aiBox.dataset.models || '[]'); } catch { models = []; }
    const tokens = n => !n ? '?' : n >= 1e6 ? `${+(n / 1e6).toFixed(1)}M` : `${Math.round(n / 1e3)}K`;
    const find = id => models.find(m => m.id === id);
    const describe = () => {
      const m = find(modelSel.value);
      const claude = provider.value === 'anthropic';
      if (!m) {
        info.textContent = models.length ? 'Not in the list from Anthropic: its limits are unknown.' : '';
        effortField.hidden = !claude;
        Array.from(effortSel.options).forEach(o => { o.disabled = false; });
        return;
      }
      const e = m.efforts || [];
      info.textContent = `${m.id} · ${tokens(m.context)} context · up to ${tokens(m.output)} out · ${m.vision ? 'reads images' : 'no images'}`
        + (e.length ? ` · effort ${e[0]} to ${e[e.length - 1]}` : ' · no effort setting');
      effortField.hidden = !claude || !e.length;
      Array.from(effortSel.options).forEach(o => { o.disabled = !e.includes(o.value); });
      if (e.length && !e.includes(effortSel.value)) {
        const below = levels.slice(0, levels.indexOf(effortSel.value)).reverse().find(l => e.includes(l));
        effortSel.value = below || e[0];
      }
      effortHelp.textContent = 'How hard Claude thinks for the writer. Analysis and descriptions use low.'
        + (m.id === aiBox.dataset.defaultModel ? ' Medium suits most writing; high for long, careful pieces.' : '');
    };
    const showFor = () => {
      const p = provider.value;
      $$('[data-ai-for]', aiBox).forEach(el => { el.hidden = !el.dataset.aiFor.split(' ').includes(p); });
      describe();
    };
    const fill = list => {
      models = list;
      const keep = modelSel.value || aiBox.dataset.defaultModel;
      const keepVision = visionSel.value;
      modelSel.replaceChildren(...list.map(m => new Option(m.name + (m.id === aiBox.dataset.defaultModel ? ' (recommended)' : ''), m.id)));
      if (keep && !find(keep)) modelSel.add(new Option(`${keep} (not in the list)`, keep));
      modelSel.value = keep;
      visionSel.replaceChildren(new Option('Same as the model', ''), ...list.filter(m => m.vision).map(m => new Option(m.name, m.id)));
      if (keepVision && !find(keepVision)) visionSel.add(new Option(keepVision, keepVision));
      visionSel.value = keepVision;
      describe();
    };
    const load = async () => {
      const key = keyInput ? keyInput.value.trim() : '';
      if (!key && !aiBox.dataset.savedKey) { status.textContent = 'Enter your API key to load the models it can use.'; return; }
      status.textContent = 'Loading the models…';
      try {
        const r = await api('ai.models', { key });
        fill(r.models || []);
        status.textContent = `${models.length} models available to this key.` + (key ? ' Save to keep the key.' : '');
      } catch (err) { status.textContent = err.message; }
    };
    provider.addEventListener('change', () => { showFor(); if (provider.value === 'anthropic' && !models.length) load(); });
    modelSel.addEventListener('change', describe);
    if (keyInput) keyInput.addEventListener('change', () => { if (provider.value === 'anthropic' && keyInput.value.trim().length > 20) load(); });
    const refresh = $('[data-claude-refresh]', aiBox);
    if (refresh) refresh.addEventListener('click', load);
    showFor();
    if (provider.value === 'anthropic' && !models.length && aiBox.dataset.savedKey) load();
  }

  // For the page builder (assets/builder.js).
  Object.assign(window.DP, { api, toast, pickImage, upload });
})();

// A button that opens a dialog written into the page (data-show-dialog="<its id>"); data-close-dialog closes it.
document.addEventListener('click', e => {
  const open = e.target.closest('[data-show-dialog]');
  if (open) { document.getElementById(open.dataset.showDialog)?.showModal(); return; }
  const close = e.target.closest('[data-close-dialog]');
  if (close) close.closest('dialog')?.close();
});
