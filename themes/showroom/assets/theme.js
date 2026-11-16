/* Showroom theme script: menus, lazy-image fade, project gallery viewer, before/after slider. */
(function () {
  'use strict';

  // ---- Mobile menu ----
  var toggle = document.querySelector('.nav-toggle');
  var nav = document.getElementById('site-nav');
  function closeNav() {
    if (!nav || !toggle) return;
    nav.classList.remove('is-open');
    toggle.setAttribute('aria-expanded', 'false');
  }
  if (toggle && nav) {
    toggle.addEventListener('click', function () {
      var open = nav.classList.toggle('is-open');
      toggle.setAttribute('aria-expanded', String(open));
    });
    nav.addEventListener('click', function (e) { if (e.target.closest('a')) closeNav(); });
    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape' && nav.classList.contains('is-open')) { closeNav(); toggle.focus(); }
    });
  }

  // ---- Site search: the magnifier opens a native <dialog> (focus stays inside, Escape closes) ----
  var sBtn = document.querySelector('.search-toggle');
  var sDlg = document.getElementById('site-search');
  if (sBtn && sDlg && typeof sDlg.showModal === 'function') {
    var sInput = sDlg.querySelector('input[type="search"]');
    var openSearch = function () {
      if (sDlg.open) return;
      closeNav();
      sDlg.showModal();
      sBtn.setAttribute('aria-expanded', 'true');
      sInput.focus();
      sInput.select();
    };
    sBtn.addEventListener('click', openSearch);
    sDlg.querySelector('.search-dialog__close').addEventListener('click', function () { sDlg.close(); });
    // A click outside the panel (on the dimmed page) closes it.
    sDlg.addEventListener('click', function (e) {
      if (e.target !== sDlg) return;
      var r = sDlg.getBoundingClientRect();
      if (e.clientY > r.bottom || e.clientY < r.top || e.clientX < r.left || e.clientX > r.right) sDlg.close();
    });
    sDlg.addEventListener('close', function () { sBtn.setAttribute('aria-expanded', 'false'); sBtn.focus(); });
    sDlg.querySelector('form').addEventListener('submit', function (e) {
      if (!sInput.value.trim()) { e.preventDefault(); sInput.focus(); }
    });
    // "/" opens it from anywhere that isn't a text field.
    document.addEventListener('keydown', function (e) {
      if (e.key !== '/' || e.ctrlKey || e.metaKey || e.altKey || sDlg.open) return;
      var t = e.target;
      if (t && (t.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName))) return;
      e.preventDefault();
      openSearch();
    });
  } else if (sBtn) {
    sBtn.hidden = true;
  }

  // ---- Sub-menus (mega menu + dropdowns): hover on desktop, click / Enter / Space everywhere ----
  var desktop = window.matchMedia('(min-width: 1024px)');
  var subs = [];
  function closeOthers(keep) { subs.forEach(function (s) { if (s.item !== keep) s.set(false); }); }
  document.querySelectorAll('.has-sub').forEach(function (item) {
    var btn = item.querySelector(':scope > .nav-link');
    var panel = item.querySelector(':scope > .mega, :scope > .dropdown');
    if (!btn || !panel) return;
    var timer, byHover = false;
    function set(open) {
      clearTimeout(timer);
      item.classList.toggle('is-open', open);
      btn.setAttribute('aria-expanded', String(open));
      if (!open) byHover = false;
    }
    subs.push({ item: item, set: set });
    btn.addEventListener('click', function () {
      if (byHover) { byHover = false; return; } // first click after a hover-open keeps it open
      var open = btn.getAttribute('aria-expanded') !== 'true';
      if (open) closeOthers(item);
      set(open);
    });
    item.addEventListener('mouseenter', function () {
      if (!desktop.matches) return;
      if (item.classList.contains('is-open')) { clearTimeout(timer); return; }
      closeOthers(item); set(true); byHover = true;
    });
    item.addEventListener('mouseleave', function () {
      if (desktop.matches) timer = setTimeout(function () { set(false); }, 200);
    });
    item.addEventListener('focusout', function (e) {
      if (desktop.matches && !item.contains(e.relatedTarget)) set(false);
    });
    item.addEventListener('keydown', function (e) {
      if (e.key === 'Escape' && item.classList.contains('is-open')) { e.stopPropagation(); set(false); btn.focus(); }
    });
    panel.addEventListener('click', function (e) { if (e.target.closest('a')) set(false); });
    document.addEventListener('click', function (e) { if (!item.contains(e.target)) set(false); });
  });

  // ---- Fade project tiles in as their images load ----
  document.querySelectorAll('.project img').forEach(function (img) {
    function done() { img.classList.add('is-loaded'); }
    if (img.complete) done(); else { img.addEventListener('load', done); img.addEventListener('error', done); }
  });

  // ---- Project gallery viewer (native <dialog>: focus trap, Escape, inert page) ----
  var dlg = document.querySelector('.lightbox');
  if (dlg && typeof dlg.showModal === 'function') {
    var btns = [].slice.call(document.querySelectorAll('.gallery__btn'));
    var img = dlg.querySelector('img');
    var cap = dlg.querySelector('.lightbox__caption');
    var count = dlg.querySelector('.lightbox__count');
    var index = 0, opener = null;
    var show = function (n) {
      index = (n + btns.length) % btns.length;
      var b = btns[index], thumb = b.querySelector('img');
      img.src = b.getAttribute('data-full') || (thumb ? thumb.currentSrc || thumb.src : '');
      img.alt = thumb ? thumb.alt : '';
      cap.textContent = b.getAttribute('data-caption') || '';
      count.textContent = (index + 1) + ' / ' + btns.length;
    };
    btns.forEach(function (b, n) {
      b.addEventListener('click', function () { opener = b; show(n); dlg.showModal(); });
    });
    dlg.querySelector('.lightbox__prev').addEventListener('click', function () { show(index - 1); });
    dlg.querySelector('.lightbox__next').addEventListener('click', function () { show(index + 1); });
    dlg.querySelector('.lightbox__close').addEventListener('click', function () { dlg.close(); });
    dlg.addEventListener('click', function (e) { if (e.target === dlg || e.target.tagName === 'FIGURE') dlg.close(); });
    dlg.addEventListener('keydown', function (e) {
      if (e.key === 'ArrowLeft') show(index - 1);
      else if (e.key === 'ArrowRight') show(index + 1);
    });
    dlg.addEventListener('close', function () { if (opener) opener.focus(); });
  }

  // ---- Before / after slider ----
  document.querySelectorAll('.ba').forEach(function (ba) {
    var range = ba.querySelector('.ba__range');
    if (!range) return;
    function set() {
      ba.style.setProperty('--pos', range.value + '%');
      range.setAttribute('aria-valuetext', range.value + '% before photo');
    }
    range.addEventListener('input', set);
    set();
  });
})();
