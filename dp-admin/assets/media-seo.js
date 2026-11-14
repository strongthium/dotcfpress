// Image SEO: count the images that need describing, then have the AI do them a few at a time, showing each result.
(() => {
  'use strict';
  const root = document.querySelector('[data-image-seo]');
  if (!root) return;
  const DP = window.DP;
  const $ = s => root.querySelector(s);
  const form = $('[data-seo-form]');
  const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
  const opts = () => {
    const fd = new FormData(form);
    return { minWords: Number(fd.get('minWords')) || 12, workers: Number(fd.get('workers')) || 2, embed: fd.getAll('embed').includes('true') };
  };
  let queue = [];
  let stopped = false;

  const scan = async () => {
    const btn = $('[data-scan]');
    btn.disabled = true;
    try {
      const r = await DP.api('media.seo.scan', opts());
      queue = r.ids;
      $('[data-scan-result]').textContent = `${r.ids.length} of ${r.total} images need it.`;
      $('[data-start]').disabled = !r.ids.length || !r.aiReady;
    } catch (err) {
      $('[data-scan-result]').textContent = err.message;
    } finally {
      btn.disabled = false;
    }
  };
  $('[data-scan]').addEventListener('click', scan);
  form.addEventListener('change', () => { $('[data-start]').disabled = true; $('[data-scan-result]').textContent = 'Count again after a change.'; });

  form.addEventListener('submit', async e => {
    e.preventDefault();
    const o = opts();
    const todo = queue.slice();
    const total = todo.length;
    if (!total) return;
    let done = 0, failed = 0;
    stopped = false;
    const panel = $('[data-seo-progress]');
    const log = $('[data-log]');
    panel.hidden = false;
    log.innerHTML = '';
    $('[data-start]').disabled = true;
    $('[data-scan]').disabled = true;
    $('[data-stop]').hidden = false;
    const status = () => {
      $('[data-bar]').style.width = `${Math.round((done + failed) / total * 100)}%`;
      $('[data-status]').textContent = `${done} optimized${failed ? `, ${failed} failed` : ''}, ${total - done - failed} to go${stopped ? ' (stopping…)' : ''}.`;
    };
    status();
    const worker = async () => {
      while (todo.length && !stopped) {
        const id = todo.shift();
        try {
          const r = await DP.api('media.seo.run', { id, minWords: o.minWords, embed: o.embed });
          done++;
          const filled = r.filled.length ? `Filled in: ${r.filled.join(', ')}.` : 'Text kept as it was.';
          log.insertAdjacentHTML('afterbegin', `<li><img src="${esc(r.thumb)}" alt="" loading="lazy"><div><strong>${esc(r.title)}</strong>
            <p class="small">${esc(r.alt)}</p><p class="small muted">${esc(filled)} ${r.tags.length} tags${o.embed ? `, written into ${r.embedded} file${r.embedded === 1 ? '' : 's'}` : ''}.</p>
            <p class="tags small">${r.tags.slice(0, 18).map(t => `<span class="tag">${esc(t)}</span>`).join(' ')}</p></div></li>`);
        } catch (err) {
          failed++;
          log.insertAdjacentHTML('afterbegin', `<li class="bad"><div><strong>Image ${id}</strong><p class="small">${esc(err.message)}</p></div></li>`);
          // A provider that refuses everything (no credit, a wrong key): stop rather than fail every image.
          if (failed >= 5 && done === 0) stopped = true;
        }
        status();
      }
    };
    await Promise.all(Array.from({ length: Math.min(o.workers, total) }, worker));
    $('[data-stop]').hidden = true;
    $('[data-scan]').disabled = false;
    $('[data-status]').textContent = `${done} optimized${failed ? `, ${failed} failed` : ''}${stopped ? ', stopped' : ''}.`;
    queue = todo;
    $('[data-start]').disabled = !queue.length;
  });
  $('[data-stop]').addEventListener('click', () => { stopped = true; });
})();
