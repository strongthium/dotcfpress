// Import from WordPress: read the dump, then import the images a few at a time (they are re-encoded, which takes a
// while) and then everything else, showing the progress and what was brought over.
(() => {
  'use strict';
  const root = document.querySelector('[data-wp-import]');
  if (!root) return;
  const DP = window.DP;
  const $ = s => root.querySelector(s);
  const form = $('[data-import-form]');
  const summary = $('[data-import-summary]');
  const progress = $('[data-import-progress]');
  const report = $('[data-import-report]');
  const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
  const opts = () => {
    const fd = new FormData(form);
    const on = n => fd.getAll(n).includes('true');
    return { dump: fd.get('dump'), wpContent: fd.get('wpContent'), prefix: fd.get('prefix'), drafts: on('drafts'), allMedia: on('allMedia'), settings: on('settings') };
  };

  form.addEventListener('submit', async e => {
    e.preventDefault();
    const btn = $('[data-inspect]');
    btn.disabled = true;
    btn.textContent = 'Reading…';
    try {
      const s = await DP.api('import.inspect', opts());
      const rows = Object.entries(s.counts).sort((a, b) => b[1] - a[1]).map(([k, v]) => `<tr><td>${esc(k)}</td><td>${v}</td></tr>`).join('');
      summary.innerHTML = `<h2>${esc(s.title || 'The WordPress site')}</h2>
        <p class="muted">${esc(s.site)} · theme <strong>${esc(s.theme)}</strong> · tables <code>${esc(s.prefix)}</code>${s.sliders ? ` · ${s.sliders} slider${s.sliders === 1 ? '' : 's'}` : ''}</p>
        ${s.plugins.length ? `<p class="muted small">Plugins: ${s.plugins.map(esc).join(', ')}</p>` : ''}
        <table class="table"><thead><tr><th>Content</th><th>Items</th></tr></thead><tbody>${rows}</tbody></table>
        <p><strong>${s.mediaToImport}</strong> image${s.mediaToImport === 1 ? '' : 's'} to import${s.mediaImported ? ` (${s.mediaImported} imported before)` : ''}.</p>
        <div class="row wrap"><button class="btn primary" type="button" data-start>Import</button></div>`;
      summary.hidden = false;
      $('[data-start]').addEventListener('click', start);
    } catch (err) {
      DP.toast(err.message, 'bad');
    } finally {
      btn.disabled = false;
      btn.textContent = 'Read the database';
    }
  });

  async function start(e) {
    e.target.disabled = true;
    progress.hidden = false;
    report.hidden = true;
    const bar = $('[data-bar]');
    const status = $('[data-status]');
    const o = opts();
    const warnings = [];
    try {
      let total = null;
      let done = 0;
      // Images, a batch at a time, until none are left.
      while (true) {
        const r = await DP.api('import.media', Object.assign({ count: 8 }, o));
        if (total === null) total = r.remaining + r.done;
        done += r.done;
        (r.warnings || []).forEach(w => warnings.includes(w) || warnings.push(w));
        bar.value = total ? Math.round(done / total * 80) : 80;
        status.textContent = `Images: ${done} of ${total}`;
        if (r.remaining === 0 || r.done === 0 && r.processed === 0) break;
      }
      status.textContent = 'Posts, pages, projects, menus and settings…';
      bar.value = 85;
      const rep = await DP.api('import.content', o);
      bar.value = 100;
      status.textContent = 'Done.';
      (rep.warnings || []).forEach(w => warnings.includes(w) || warnings.push(w));
      const line = (n, what) => n ? `<li><strong>${n}</strong> ${what}</li>` : '';
      report.innerHTML = `<h2>Imported</h2><ul>
        ${line(done, 'images')}${line(rep.terms, 'categories and tags')}${line(rep.posts, 'posts')}${line(rep.pages, 'pages')}
        ${line(rep.portfolio, 'portfolio projects')}${line(rep.testimonials, 'testimonials')}${line(rep.forms, 'forms')}
        ${line(rep.menus, 'menus')}${line(rep.redirects, 'redirects from old addresses')}</ul>
        ${warnings.length ? `<details><summary>${warnings.length} note${warnings.length === 1 ? '' : 's'}</summary><ul class="small">${warnings.map(w => `<li>${esc(w)}</li>`).join('')}</ul></details>` : ''}
        <p class="muted">Code the old theme had in its own files (analytics, chat widgets) is not in the database: add it in Settings, Code.</p>
        <div class="row wrap"><a class="btn" href="posts.cfm?type=page">See the pages</a><a class="btn ghost" href="/" target="_blank" rel="noopener">View the site</a></div>`;
      report.hidden = false;
    } catch (err) {
      status.textContent = 'Stopped: ' + err.message + ' Importing again carries on where it stopped.';
      DP.toast(err.message, 'bad');
    } finally {
      e.target.disabled = false;
    }
  }

  root.querySelector('[data-forget]')?.addEventListener('click', async () => {
    if (!confirm('Forget the earlier import? What it brought over stays; importing again adds it all as new.')) return;
    try { await DP.api('import.forget', {}); DP.toast('The earlier import is forgotten.', 'ok'); root.querySelector('[data-import-forget]').remove(); }
    catch (err) { DP.toast(err.message, 'bad'); }
  });
})();
