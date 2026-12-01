// DotCFPress page builder: sections of columns of elements, edited on a live canvas. Drag elements and sections from
// the library or around the canvas, type straight into headings and text, and set everything else in the inspector.
// The layout is kept as JSON (the blocks field); DotCFPress turns it into the page's HTML when the post is saved.
(() => {
  'use strict';
  const root = document.querySelector('[data-builder]');
  if (!root) return;
  const form = root.closest('form');
  const $ = (sel, el = document) => el.querySelector(sel);
  const $$ = (sel, el = document) => [...el.querySelectorAll(sel)];
  const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
  const uid = () => Math.random().toString(36).slice(2, 10) + Date.now().toString(36).slice(-3);
  const clone = o => JSON.parse(JSON.stringify(o));
  const debounce = (fn, ms) => { let t; const d = (...a) => { clearTimeout(t); t = setTimeout(() => fn(...a), ms); }; d.flush = (...a) => { clearTimeout(t); fn(...a); }; return d; };
  const DP = window.DP;
  const config = JSON.parse($('[data-builder-config]')?.textContent || '{}');
  const blocksInput = $('[data-blocks]', form);
  const modeInput = $('[data-editor-mode]', form);
  const source = $('[data-rte-source]', form);
  const rte = $('[data-rte]', form);
  const inspectorBox = $('[data-dpb-inspector]');

  // ------------------------------------------------------------------ element types

  const ALIGN = [['', 'Auto'], ['left', 'Left'], ['center', 'Centre'], ['right', 'Right']];
  const BTN_STYLES = [['primary', 'Filled'], ['outline', 'Outline'], ['link', 'Text link']];
  const f = {
    text: (k, label, extra) => Object.assign({ k, t: 'text', label }, extra),
    area: (k, label, extra) => Object.assign({ k, t: 'textarea', label }, extra),
    sel: (k, label, options, extra) => Object.assign({ k, t: 'select', label, options }, extra),
    seg: (k, label, options, extra) => Object.assign({ k, t: 'segmented', label, options }, extra),
    num: (k, label, extra) => Object.assign({ k, t: 'number', label }, extra),
    range: (k, label, min, max, step, unit, extra) => Object.assign({ k, t: 'range', label, min, max, step, unit }, extra),
    toggle: (k, label, extra) => Object.assign({ k, t: 'toggle', label }, extra),
    color: (k, label, extra) => Object.assign({ k, t: 'color', label }, extra),
    media: (k, label, extra) => Object.assign({ k, t: 'media', label }, extra),
    url: (k, label, extra) => Object.assign({ k, t: 'url', label }, extra),
    code: (k, label, extra) => Object.assign({ k, t: 'code', label }, extra),
  };
  const textStyle = s => {
    const st = [];
    if (s.align) st.push('text-align:' + s.align);
    if (s.color) st.push('color:' + s.color);
    return st.length ? ` style="${esc(st.join(';'))}"` : '';
  };
  // Editable text on the canvas (data-edit is the setting's path).
  const ed = (on, path, rich) => on ? ` data-edit="${path}"${rich ? ' data-rich' : ''} contenteditable="true" spellcheck="true"` : '';
  const img = (s, key = 'mediaId', cls = '') => s[key] && s[key + 'Src'] ? `<img src="${esc(s[key + 'Src'])}" alt="${esc(s.alt || '')}"${cls ? ` class="${cls}"` : ''}>` : '';
  const placeholder = (text, icon = '▦') => `<div class="dpb-ph"><span>${icon}</span>${esc(text)}</div>`;
  // A code element on the canvas: what it is and how long, and a button that opens its code in a dialog.
  const codeBox = (code, what, markup) => {
    const text = String(code || '').trim();
    const lines = text ? text.split('\n').length : 0;
    const gist = (markup ? text.replace(/<(script|style)\b[\s\S]*?<\/\1>/gi, ' ').replace(/<[^>]*>/g, ' ') : text).replace(/\s+/g, ' ').trim().slice(0, 90);
    return `<div class="dpb-code-box" title="Double-click to open the code"><span class="dpb-code-icon" aria-hidden="true">&lt;/&gt;</span><span class="dpb-code-text"><strong>${what}</strong><small>${lines ? `Contains ${lines} line${lines === 1 ? '' : 's'} of code${gist ? ' · ' + esc(gist) : ''}` : 'Empty'}</small></span><button type="button" class="btn small" data-code-open>Open code</button></div>`;
  };
  const btn = (label, style, e, path) => label || e ? `<a class="dpb-btn dpb-btn-${style}"${e ? '' : ' href="#"'}${ed(e, path)}>${label || ''}</a>` : '';

  const TYPES = {
    heading: {
      label: 'Heading', icon: 'H', group: 'Text', defaults: { text: 'A clear heading', level: 2, align: '', color: '' },
      fields: [f.seg('level', 'Level', [[1, 'H1'], [2, 'H2'], [3, 'H3'], [4, 'H4']]), f.seg('align', 'Alignment', ALIGN), f.color('color', 'Colour')],
      render: (s, e) => `<h${s.level || 2} class="dpb-heading"${textStyle(s)}${ed(e, 'text')}>${s.text || ''}</h${s.level || 2}>`,
    },
    text: {
      label: 'Text', icon: '¶', group: 'Text', defaults: { html: '<p>Write something worth reading. Select words to make them bold, italic or a link.</p>', size: 'm', align: '' },
      fields: [f.seg('size', 'Size', [['s', 'Small'], ['m', 'Normal'], ['l', 'Large']]), f.seg('align', 'Alignment', ALIGN.concat([['justify', 'Justify']])), f.color('color', 'Colour'), f.toggle('dropcap', 'Large first letter (drop cap)')],
      render: (s, e) => `<div class="dpb-text dpb-size-${s.size || 'm'}${s.dropcap ? ' dpb-dropcap' : ''}"${textStyle(s)}${ed(e, 'html', true)}>${s.html || (e ? '<p></p>' : '')}</div>`,
    },
    list: {
      label: 'List', icon: '☰', group: 'Text', defaults: { items: ['First point', 'Second point', 'Third point'], style: 'checks' },
      fields: [f.seg('style', 'Style', [['bullets', '•'], ['numbers', '1.'], ['checks', '✓'], ['icon', '★'], ['none', 'None']]), f.text('icon', 'Icon', { placeholder: '★, →, ✓', showIf: s => s.style === 'icon' }),
        f.seg('size', 'Size', [['s', 'Small'], ['m', 'Normal'], ['l', 'Large']]), f.color('color', 'Text colour'), f.color('iconColor', 'Mark colour', { showIf: s => ['checks', 'icon'].includes(s.style) }),
        { k: 'items', t: 'lines', label: 'Items', help: 'One per line. On the canvas, Enter adds an item.' }],
      render: (s, e) => {
        const tag = s.style === 'numbers' ? 'ol' : 'ul';
        const st = [s.color ? 'color:' + s.color : '', s.iconColor ? '--dpb-list-mark:' + s.iconColor : '', s.style === 'icon' && s.icon ? `--dpb-list-icon:'${s.icon}'` : ''].filter(Boolean).join(';');
        return `<${tag} class="dpb-list dpb-list-${s.style || 'bullets'} dpb-size-${s.size || 'm'}"${st ? ` style="${esc(st)}"` : ''}>${(s.items || []).map((t, i) => `<li${ed(e, 'items.' + i)} data-list-item>${t}</li>`).join('')}</${tag}>`;
      },
    },
    quote: {
      label: 'Quote', icon: '❝', group: 'Text', defaults: { text: 'Words that stay with the reader.', cite: 'Someone wise', style: 'default' },
      fields: [f.seg('style', 'Style', [['default', 'Bar'], ['large', 'Large'], ['plain', 'Plain']])],
      render: (s, e) => `<blockquote class="dpb-quote dpb-quote-${s.style || 'default'}"><p${ed(e, 'text')}>${s.text || ''}</p>${s.cite || e ? `<cite${ed(e, 'cite')}>${s.cite || ''}</cite>` : ''}</blockquote>`,
    },
    button: {
      label: 'Button', icon: '⬭', group: 'Text', defaults: { text: 'Get started', url: '/contact/', style: 'primary', text2: '', url2: '', style2: 'outline', align: 'left', size: 'm', newTab: false },
      fields: [f.text('text', 'Text'), f.url('url', 'Link'), f.seg('style', 'Style', BTN_STYLES), f.text('text2', 'Second button', { placeholder: 'Empty: one button' }),
        f.url('url2', 'Second link', { showIf: s => !!s.text2 }), f.seg('style2', 'Second style', BTN_STYLES, { showIf: s => !!s.text2 }),
        f.seg('align', 'Alignment', [['', 'Auto'], ['left', 'Left'], ['center', 'Centre'], ['right', 'Right'], ['stretch', 'Fill']]), f.seg('size', 'Size', [['s', 'S'], ['m', 'M'], ['l', 'L']]),
        f.color('background', 'Button colour', { help: 'Empty: the theme\'s accent.' }), f.color('textColor', 'Text colour'), f.toggle('newTab', 'Open in a new tab')],
      render: (s, e) => {
        const st = [s.background ? '--dpb-accent:' + s.background : '', s.textColor ? '--dpb-btn-fg:' + s.textColor : ''].filter(Boolean).join(';');
        return `<div class="dpb-buttons${s.align ? ' dpb-justify-' + s.align : ''} dpb-btn-${s.size || 'm'}"${st ? ` style="${esc(st)}"` : ''}>${btn(s.text, s.style || 'primary', e, 'text')}${s.text2 ? btn(s.text2, s.style2 || 'outline', e, 'text2') : ''}</div>`;
      },
    },
    image: {
      label: 'Image', icon: '🖼', group: 'Media', defaults: { mediaId: 0, alt: '', caption: '', link: '', size: 'full', align: 'center', rounded: true },
      fields: [f.media('mediaId', 'Image'), f.text('alt', 'Alternative text', { placeholder: 'Empty: the image\'s own', help: 'What the image shows, for people who can\'t see it.' }),
        f.text('caption', 'Caption'), f.url('link', 'Link'), f.seg('size', 'Size', [['s', 'S'], ['m', 'M'], ['l', 'L'], ['full', 'Full']]), f.seg('align', 'Alignment', ALIGN.slice(1)), f.toggle('rounded', 'Rounded corners'), f.toggle('shadow', 'Shadow'), f.toggle('newTab', 'Open the link in a new tab', { showIf: s => !!s.link })],
      render: (s, e) => s.mediaId ? `<figure class="dpb-figure dpb-size-${s.size || 'full'} dpb-align-${s.align || 'center'}">${img(s, 'mediaId', [s.rounded ? 'dpb-rounded' : '', s.shadow ? 'dpb-shadow' : ''].filter(Boolean).join(' '))}${s.caption ? `<figcaption>${esc(s.caption)}</figcaption>` : ''}</figure>` : (e ? placeholder('Choose an image in the inspector, or drop one here', '🖼') : ''),
    },
    gallery: {
      label: 'Gallery', icon: '▦', group: 'Media', defaults: { mediaIds: [], mediaIdsSrc: [], columns: 3 },
      fields: [{ k: 'mediaIds', t: 'gallery', label: 'Images' }, f.range('columns', 'Columns', 1, 6, 1, '')],
      render: (s, e) => (s.mediaIds || []).length ? `<div class="dp-gallery dpb-gallery-preview" style="--dp-cols:${s.columns || 3}">${(s.mediaIdsSrc || []).map(src => `<figure class="dp-gallery-item"><img src="${esc(src)}" alt=""></figure>`).join('')}</div>` : (e ? placeholder('Add images in the inspector', '▦') : ''),
    },
    video: {
      label: 'Video', icon: '▶', group: 'Media', defaults: { url: '', title: '' },
      fields: [f.text('url', 'Address', { placeholder: 'https://www.youtube.com/watch?v=… or Vimeo, or an .mp4' }), f.text('title', 'Title', { help: 'Read out by screen readers.' })],
      render: (s, e) => {
        const yt = /(?:youtube(?:-nocookie)?\.com\/(?:watch\?(?:.*&)?v=|embed\/|shorts\/|live\/)|youtu\.be\/)([A-Za-z0-9_-]{6,})/i.exec(s.url || '');
        if (yt) return `<div class="dp-embed dpb-video-ph"><img src="https://i.ytimg.com/vi/${esc(yt[1])}/hqdefault.jpg" alt=""><span>▶</span></div>`;
        if (/vimeo\.com\/(?:video\/)?\d+/i.test(s.url || '') || /\.(mp4|webm)(\?|$)/i.test(s.url || '')) return `<div class="dp-embed dpb-video-ph"><span>▶</span><small>${esc(s.url)}</small></div>`;
        return e ? placeholder('Paste a YouTube or Vimeo address in the inspector', '▶') : '';
      },
    },
    feature: {
      label: 'Feature', icon: '★', group: 'Content', defaults: { icon: '⚡', mediaId: 0, title: 'Fast by default', text: 'A sentence or two about why this matters to the reader.', linkText: '', url: '', align: 'left' },
      fields: [f.text('icon', 'Icon', { help: 'An emoji or a character. An image replaces it.' }), f.media('mediaId', 'Icon image'), f.seg('align', 'Alignment', ALIGN.slice(1)), f.text('linkText', 'Link text', { placeholder: 'Learn more' }), f.url('url', 'Link', { showIf: s => !!s.linkText })],
      render: (s, e) => `<div class="dpb-feature-box dpb-text-${s.align || 'left'}">${s.mediaId ? img(s, 'mediaId', 'dpb-feature-img') : (s.icon ? `<span class="dpb-icon">${esc(s.icon)}</span>` : '')}<h3${ed(e, 'title')}>${s.title || ''}</h3><p${ed(e, 'text')}>${s.text || ''}</p>${s.linkText ? `<a class="dpb-more">${esc(s.linkText)}</a>` : ''}</div>`,
    },
    card: {
      label: 'Card', icon: '▭', group: 'Content', defaults: { mediaId: 0, alt: '', title: 'Card title', text: 'A short description that makes people want to click.', buttonText: 'Read more', url: '', style: 'link' },
      fields: [f.media('mediaId', 'Image'), f.text('alt', 'Alternative text'), f.text('buttonText', 'Button text', { placeholder: 'Empty: no button' }), f.url('url', 'Link'), f.seg('style', 'Button style', BTN_STYLES), f.toggle('newTab', 'Open in a new tab')],
      render: (s, e) => `<article class="dpb-card-box">${s.mediaId ? `<div class="dpb-card-media">${img(s)}</div>` : (e ? `<div class="dpb-card-media">${placeholder('Image', '🖼')}</div>` : '')}<div class="dpb-card-body"><h3${ed(e, 'title')}>${s.title || ''}</h3><p${ed(e, 'text')}>${s.text || ''}</p>${btn(s.buttonText, s.style || 'link', e, 'buttonText')}</div></article>`,
    },
    cta: {
      label: 'Call to action', icon: '📣', group: 'Content', defaults: { title: 'Ready when you are', text: 'Tell people what happens when they click.', buttonText: 'Get in touch', url: '/contact/', layout: 'row', background: '', textColor: '' },
      fields: [f.text('buttonText', 'Button text'), f.url('url', 'Link'), f.seg('layout', 'Layout', [['row', 'Side by side'], ['stacked', 'Stacked']]), f.color('background', 'Background'), f.color('textColor', 'Text colour'), f.color('buttonColor', 'Button colour'), f.toggle('newTab', 'Open in a new tab')],
      render: (s, e) => {
        const st = [s.background ? '--dpb-cta-bg:' + s.background : '', s.textColor ? '--dpb-cta-fg:' + s.textColor : '', s.buttonColor ? '--dpb-accent:' + s.buttonColor : ''].filter(Boolean).join(';');
        return `<div class="dpb-cta-box dpb-cta-${s.layout || 'row'}"${st ? ` style="${esc(st)}"` : ''}><div class="dpb-cta-copy"><h2${ed(e, 'title')}>${s.title || ''}</h2><p${ed(e, 'text')}>${s.text || ''}</p></div><div class="dpb-buttons">${btn(s.buttonText, 'primary', e, 'buttonText')}</div></div>`;
      },
    },
    testimonial: {
      label: 'Testimonial', icon: '💬', group: 'Content', defaults: { quote: 'It changed how our team works. We shipped in half the time.', name: 'Alex Morgan', role: 'Head of Product', mediaId: 0 },
      fields: [f.media('mediaId', 'Photo')],
      render: (s, e) => `<figure class="dpb-testimonial-box"><blockquote><p${ed(e, 'quote')}>${s.quote || ''}</p></blockquote><figcaption>${img(s, 'mediaId', 'dpb-avatar')}<span class="dpb-who"><strong${ed(e, 'name')}>${s.name || ''}</strong><span${ed(e, 'role')}>${s.role || ''}</span></span></figcaption></figure>`,
    },
    stat: {
      label: 'Number', icon: '#', group: 'Content', defaults: { number: '98', prefix: '', suffix: '%', label: 'of customers stay a second year', align: 'center' },
      fields: [f.text('prefix', 'Before', { placeholder: '$' }), f.text('number', 'Number'), f.text('suffix', 'After', { placeholder: '%, k, +' }), f.seg('align', 'Alignment', ALIGN.slice(1))],
      render: (s, e) => `<div class="dpb-stat-box dpb-text-${s.align || 'center'}"><strong>${esc(s.prefix || '')}${esc(s.number || '')}${esc(s.suffix || '')}</strong><span${ed(e, 'label')}>${s.label || ''}</span></div>`,
    },
    accordion: {
      label: 'Accordion / FAQ', icon: '≡', group: 'Content', defaults: { items: [{ title: 'What is included?', text: '<p>Everything you need to get going.</p>' }, { title: 'Can I change plans later?', text: '<p>Yes, at any time.</p>' }], faq: true, openFirst: false },
      fields: [{ k: 'items', t: 'items', label: 'Questions', sub: [{ k: 'title', t: 'text', label: 'Question' }, { k: 'text', t: 'textarea', label: 'Answer' }], add: () => ({ title: 'New question', text: '<p>The answer.</p>' }) },
        f.toggle('faq', 'Questions and answers (FAQ data for search engines)'), f.toggle('openFirst', 'First one open')],
      render: (s, e) => `<div class="dpb-accordion-box">${(s.items || []).map((it, i) => e
        ? `<div class="dpb-acc-item"><div class="dpb-acc-q"${ed(e, `items.${i}.title`)}>${it.title || ''}</div><div class="dpb-accordion-body"${ed(e, `items.${i}.text`, true)}>${it.text || ''}</div></div>`
        : `<details${i === 0 && s.openFirst ? ' open' : ''}><summary>${it.title || ''}</summary><div class="dpb-accordion-body">${it.text || ''}</div></details>`).join('')}</div>`,
    },
    spacer: {
      label: 'Space', icon: '↕', group: 'Layout', defaults: { height: 40 },
      fields: [f.range('height', 'Height', 0, 300, 4, 'px')],
      render: (s, e) => `<div class="dpb-spacer${e ? ' dpb-spacer-edit' : ''}" style="height:${Number(s.height) || 0}px"></div>`,
    },
    divider: {
      label: 'Divider', icon: '—', group: 'Layout', defaults: { style: 'solid', width: 100, align: 'center', color: '' },
      fields: [f.seg('style', 'Style', [['solid', 'Solid'], ['dashed', 'Dashed'], ['dotted', 'Dotted']]), f.range('length', 'Length', 0, 600, 10, 'px', { help: '0: use the width below.' }),
        f.range('width', 'Width', 5, 100, 5, '%', { showIf: s => !Number(s.length) }), f.range('thickness', 'Thickness', 1, 12, 1, 'px'), f.seg('align', 'Alignment', ALIGN.slice(1)), f.color('color', 'Colour')],
      render: s => `<hr class="dpb-divider dpb-divider-${s.style || 'solid'} dpb-align-${s.align || 'center'}" style="width:${Number(s.length) ? `min(100%, ${Number(s.length)}px)` : (Number(s.width) || 100) + '%'}${Number(s.thickness) ? ';border-top-width:' + Number(s.thickness) + 'px' : ''}${s.color ? ';border-color:' + esc(s.color) : ''}">`,
    },
    posts: {
      label: 'Blog posts', icon: '🗞', group: 'Site content', defaults: { count: 3, category: '', layout: 'boxes', columns: 3, excerpt: true, image: true },
      fields: [f.seg('layout', 'Layout', [['boxes', 'Boxes'], ['masonry', 'Masonry'], ['list', 'Titles'], ['minimal', 'Minimal']]), f.range('columns', 'Columns', 1, 4, 1, '', { showIf: s => ['boxes', 'masonry'].includes(s.layout) }),
        f.range('count', 'How many', 1, 20, 1, ''), f.sel('category', 'Category', [['', 'All']].concat((config.categories || []).map(c => [c.slug, c.name]))),
        f.toggle('image', 'Images', { showIf: s => !['list', 'minimal'].includes(s.layout) }), f.toggle('excerpt', 'Excerpts', { showIf: s => !['list', 'minimal'].includes(s.layout) })],
      render: s => `<div class="dpb-dynamic"><strong>Blog posts · ${esc(s.layout || 'list')}</strong><span>${Number(s.count) || 3} newest${s.category ? ' in ' + esc(s.category) : ''}${['boxes', 'masonry'].includes(s.layout) ? ', ' + (Number(s.columns) || 3) + ' columns' : ''}</span></div>`,
    },
    form: {
      label: 'Form', icon: '✉', group: 'Dynamic', defaults: { slug: (config.forms || [])[0]?.slug || '' },
      fields: [f.sel('slug', 'Form', (config.forms || []).map(x => [x.slug, x.title]), { help: 'Forms are made in Forms.' })],
      render: s => `<div class="dpb-dynamic"><strong>Form</strong><span>${esc(((config.forms || []).find(x => x.slug === s.slug) || {}).title || 'Choose a form')}</span></div>`,
    },
    toc: {
      label: 'Contents', icon: '⋮', group: 'Dynamic', defaults: { title: 'Contents' },
      fields: [f.text('title', 'Label')],
      render: s => `<div class="dpb-dynamic"><strong>${esc(s.title || 'Contents')}</strong><span>Links to this page's headings</span></div>`,
    },
    html: {
      label: 'HTML', icon: '</>', group: 'Advanced', defaults: { code: '<p>Your HTML or [shortcode]</p>' },
      fields: [f.code('code', 'HTML', { help: 'Shown as written: shortcodes work, scripts run. Check it before publishing.' })],
      // In the editor a box that says it holds code (its scripts, styles and handlers only run on the page).
      render: (s, e) => e ? codeBox(s.code, 'HTML code', true) : s.code || '',
    },
    code: {
      label: 'Code', icon: '{ }', group: 'Advanced', defaults: { code: 'const answer = 42;' },
      fields: [f.code('code', 'Code')],
      render: (s, e) => e ? codeBox(s.code, 'Code block') : `<pre class="dpb-code"><code>${esc(s.code || '')}</code></pre>`,
    },
    portfolio: {
      label: 'Portfolio', icon: '▤', group: 'Site content', defaults: { type: 'standard', columns: 4, category: '', filter: true, count: 24, more: true, show: 8, ratio: 'square', gap: 'normal', hover: 'zoom', details: 'category', order: 'menu' },
      fields: [
        f.sel('type', 'Layout', [['standard', 'Standard (title under the image)'], ['gallery', 'Gallery (title over the image)'], ['masonry', 'Masonry'], ['pinterest', 'Pinterest (masonry, title over)'], ['list', 'List (image beside the text)'], ['featured', 'Featured (the first one large)'], ['carousel', 'Carousel (a sliding row)']]),
        f.range('columns', 'Columns', 1, 6, 1, ''),
        f.sel('category', 'Projects in', [['', 'Every category']].concat((config.portfolioCategories || []).map(c => [c.slug, c.name]))),
        f.toggle('filter', 'Filter buttons (by the categories under it)', { showIf: s => s.type !== 'carousel' }),
        f.range('count', 'Most projects', 1, 120, 1, ''),
        f.toggle('more', '"Load more" button', { showIf: s => s.type !== 'carousel' }),
        f.range('show', 'Shown at first', 2, 48, 1, '', { showIf: s => s.more && s.type !== 'carousel' }),
        f.seg('ratio', 'Image shape', [['square', 'Square'], ['landscape', 'Wide'], ['portrait', 'Tall'], ['original', 'As is']], { showIf: s => !['masonry', 'pinterest'].includes(s.type) }),
        f.seg('gap', 'Space between', [['none', 'Joined'], ['small', 'S'], ['normal', 'M'], ['large', 'L']]),
        f.seg('hover', 'On hover', [['zoom', 'Zoom'], ['overlay', 'Darken'], ['outline', 'Outline']]),
        f.seg('details', 'Under the title', [['category', 'Category'], ['excerpt', 'Excerpt'], ['none', 'Nothing']]),
        f.seg('order', 'Order', [['menu', 'Set order'], ['date', 'Newest'], ['title', 'A–Z'], ['random', 'Random']]),
      ],
      render: s => {
        const n = Math.min(Number(s.more ? s.show : s.count) || 8, Number(s.columns) * 2);
        const cat = (config.portfolioCategories || []).find(c => c.slug === s.category);
        return `<div class="dpb-dynamic dpb-pf-preview"><strong>Portfolio · ${esc(s.type)}${cat ? ' · ' + esc(cat.name.replace(/^[— ]+/, '')) : ''}</strong><span>${s.filter && s.type !== 'carousel' ? 'With filter buttons · ' : ''}${s.more && s.type !== 'carousel' ? `${s.show} at first, then "Load more"` : `up to ${s.count}`} · shown with the real projects on the page</span>
          <div class="dpb-pf-skeleton" style="--dp-cols:${Number(s.columns) || 3}">${Array.from({ length: n }, () => '<i></i>').join('')}</div></div>`;
      },
    },
    testimonials: {
      label: 'Testimonials', icon: '❝', group: 'Site content', defaults: { layout: 'slider', category: '', count: 10, columns: 1, autoplay: 7 },
      fields: [f.seg('layout', 'Layout', [['slider', 'Slider'], ['grid', 'Grid'], ['list', 'List']]), f.range('columns', 'Side by side', 1, 4, 1, ''),
        f.sel('category', 'From', [['', 'Every testimonial']].concat((config.testimonialCategories || []).map(c => [c.slug, c.name]))),
        f.sel('service', 'About', [['', 'Any service']].concat((config.services || []).map(p => [String(p.id), p.title])), { help: 'Only the testimonials whose Service is this page.' }),
        f.range('count', 'Most testimonials', 1, 50, 1, ''), f.range('autoplay', 'Next slide after', 0, 20, 1, ' s', { showIf: s => s.layout === 'slider', help: '0: only with the arrows.' })],
      render: s => {
        const svc = (config.services || []).find(p => String(p.id) === String(s.service || ''));
        return `<div class="dpb-dynamic"><strong>Testimonials · ${esc(s.layout)}</strong><span>Up to ${Number(s.count)} from Testimonials${s.category ? ' (' + esc(s.category) + ')' : ''}${svc ? ' about ' + esc(svc.title) : ''}, ${Number(s.columns)} side by side</span></div>`;
      },
    },
    slider: {
      label: 'Hero slider', icon: '◫', group: 'Media', defaults: { items: [{ title: 'Kitchens made to be lived in', text: 'Design, build and install, from one team.', buttonText: 'Book a consultation', url: '/contact/', mediaId: 0 }], height: 'l', align: 'center', overlay: 35, autoplay: 6, firstIsH1: false },
      fields: [{ k: 'items', t: 'items', label: 'Slides', sub: [{ k: 'mediaId', t: 'media', label: 'Image' }, { k: 'eyebrow', t: 'text', label: 'Above the title' }, { k: 'title', t: 'text', label: 'Title' }, { k: 'text', t: 'text', label: 'Text' }, { k: 'buttonText', t: 'text', label: 'Button' }, { k: 'url', t: 'text', label: 'Link' }, { k: 'buttonText2', t: 'text', label: 'Second button' }, { k: 'url2', t: 'text', label: 'Second link' }], add: () => ({ title: 'Another slide', text: '', buttonText: '', url: '', mediaId: 0 }) },
        f.seg('height', 'Height', [['s', 'S'], ['m', 'M'], ['l', 'L'], ['screen', 'Screen']]), f.seg('align', 'Text', ALIGN.slice(1)), f.color('titleColor', 'Title colour'),
        f.range('overlay', 'Darken the images', 0, 90, 5, '%'), f.range('autoplay', 'Next slide after', 0, 20, 1, ' s'), f.text('scrollHint', 'Hint at the bottom', { placeholder: 'Scroll down for more' }), f.toggle('firstIsH1', 'The first title is the page\'s main heading (H1)')],
      render: s => {
        const sl = (s.items || [])[0] || {};
        return `<div class="dpb-hero dpb-hero-${s.height || 'l'} dpb-text-${s.align || 'center'}" style="--dpb-overlay:${(Number(s.overlay) || 0) / 100}${s.titleColor ? ';--dpb-hero-title:' + esc(s.titleColor) : ''}"><div class="dpb-hero-slide">${sl.mediaIdSrc ? `<img class="dpb-hero-bg" src="${esc(sl.mediaIdSrc)}" alt="">` : ''}<div class="dpb-hero-copy">${sl.eyebrow ? `<p class="dpb-hero-eyebrow">${esc(sl.eyebrow)}</p>` : ''}<h2>${esc(sl.title || '')}</h2><p>${esc(sl.text || '')}</p>${sl.buttonText || sl.buttonText2 ? `<div class="dpb-buttons">${sl.buttonText ? `<a class="dpb-btn dpb-btn-primary">${esc(sl.buttonText)}</a>` : ''}${sl.buttonText2 ? `<a class="dpb-btn dpb-btn-outline">${esc(sl.buttonText2)}</a>` : ''}</div>` : ''}</div></div>${s.scrollHint ? `<span class="dpb-hero-scroll">${esc(s.scrollHint)}</span>` : ''}${(s.items || []).length > 1 ? `<span class="dpb-hero-count">1 of ${(s.items || []).length} slides</span>` : ''}</div>`;
      },
    },
    banner: {
      label: 'Image banner', icon: '▣', group: 'Media', defaults: { mediaId: 0, title: 'Kitchens', subtitle: 'See the work', url: '', alt: '' },
      fields: [f.media('mediaId', 'Image'), f.url('url', 'Link'), f.text('alt', 'Alternative text'), f.toggle('newTab', 'Open in a new tab', { showIf: s => !!s.url })],
      render: (s, e) => s.mediaId ? `<div class="dpb-banner-box">${img(s)}<span class="dpb-banner-copy"><span class="dpb-banner-sub"${ed(e, 'subtitle')}>${s.subtitle || ''}</span><span class="dpb-banner-title"${ed(e, 'title')}>${s.title || ''}</span></span></div>` : placeholder('Choose the banner\'s image', '▣'),
    },
    videobutton: {
      label: 'Video button', icon: '⏵', group: 'Media', defaults: { url: '', mediaId: 0, label: 'Watch the video' },
      fields: [f.text('url', 'Video address', { placeholder: 'https://www.youtube.com/watch?v=… or Vimeo' }), f.media('mediaId', 'Picture behind the button'), f.text('label', 'Label', { help: 'Read out by screen readers; shown when there is no picture.' })],
      render: s => `<div class="dpb-video-button${s.mediaId ? ' has-poster' : ''}">${s.mediaId ? img(s) : ''}<span class="dpb-play"></span>${s.mediaId ? '' : `<span class="dpb-play-label">${esc(s.label || '')}</span>`}</div>`,
    },
    logos: {
      label: 'Logos', icon: '◎', group: 'Media', defaults: { mediaIds: [], mediaIdsSrc: [], columns: 5, grey: true, carousel: false },
      fields: [{ k: 'mediaIds', t: 'gallery', label: 'Logos' }, f.range('columns', 'In a row', 2, 8, 1, ''), f.toggle('grey', 'Grey until hovered'), f.toggle('carousel', 'Slide them')],
      render: s => (s.mediaIds || []).length ? `<div class="dpb-logos-box${s.grey ? ' is-grey' : ''}" style="--dp-cols:${s.columns || 5}"><div class="dpb-logos-row">${(s.mediaIdsSrc || []).map(src => `<div class="dpb-logo"><img src="${esc(src)}" alt=""></div>`).join('')}</div></div>` : placeholder('Add logos in the inspector', '◎'),
    },
    tabs: {
      label: 'Tabs', icon: '⊟', group: 'Content', defaults: { items: [{ title: 'Design', text: '<p>We measure, listen and draw.</p>' }, { title: 'Build', text: '<p>Made to order in our shop.</p>' }, { title: 'Install', text: '<p>Fitted by our own team.</p>' }], style: 'line' },
      fields: [{ k: 'items', t: 'items', label: 'Tabs', sub: [{ k: 'title', t: 'text', label: 'Tab' }, { k: 'text', t: 'textarea', label: 'Content' }], add: () => ({ title: 'New tab', text: '<p>Content.</p>' }) },
        f.seg('style', 'Style', [['line', 'Underlined'], ['boxed', 'Boxed']])],
      render: (s, e) => `<div class="dpb-tabs-box dpb-tabs-${s.style || 'line'}"><div class="dpb-tablist">${(s.items || []).map((it, i) => `<button type="button" aria-selected="${i === 0}"${ed(e, `items.${i}.title`)}>${it.title || ''}</button>`).join('')}</div><div class="dpb-tabpanel"${ed(e, 'items.0.text', true)}>${(s.items || [])[0]?.text || ''}</div></div>`,
    },
    progress: {
      label: 'Progress bars', icon: '▬', group: 'Content', defaults: { items: [{ label: 'Design', percent: 95 }, { label: 'Craftsmanship', percent: 90 }, { label: 'On time', percent: 85 }] },
      fields: [{ k: 'items', t: 'items', label: 'Bars', sub: [{ k: 'label', t: 'text', label: 'Label' }, { k: 'percent', t: 'number', label: 'Percent' }], add: () => ({ label: 'Skill', percent: 80 }) }],
      render: s => `<div class="dpb-progress-box">${(s.items || []).map(it => `<div class="dpb-bar"><div class="dpb-bar-label"><span>${esc(String(it.label || '').replace(/<[^>]+>/g, ''))}</span><span>${Number(it.percent) || 0}%</span></div><div class="dpb-bar-track"><span style="width:${Math.min(100, Number(it.percent) || 0)}%"></span></div></div>`).join('')}</div>`,
    },
    pie: {
      label: 'Circle chart', icon: '◔', group: 'Content', defaults: { percent: 85, title: 'Repeat clients', text: '' },
      fields: [f.range('percent', 'Percent', 0, 100, 1, '%')],
      render: (s, e) => `<div class="dpb-pie-box"><div class="dpb-pie" style="--dp-pct:${Number(s.percent) || 0}"><strong>${Number(s.percent) || 0}%</strong></div><h3${ed(e, 'title')}>${s.title || ''}</h3>${s.text || e ? `<p${ed(e, 'text')}>${s.text || ''}</p>` : ''}</div>`,
    },
    pricing: {
      label: 'Pricing table', icon: '$', group: 'Content', defaults: { title: 'Refresh', price: '$9,900', period: 'from', features: ['New doors and drawer fronts', 'Hardware', 'Installation'], buttonText: 'Get a quote', url: '/contact/', featured: false, badge: '' },
      fields: [f.text('price', 'Price'), f.text('period', 'After the price', { placeholder: '/month, from, per room' }), { k: 'features', t: 'lines', label: 'What is included' }, f.url('url', 'Button link'), f.toggle('featured', 'Stand out (the recommended one)'), f.text('badge', 'Badge', { placeholder: 'Most popular' })],
      render: (s, e) => `<div class="dpb-pricing-box${s.featured ? ' is-featured' : ''}">${s.badge ? `<p class="dpb-pricing-badge">${esc(s.badge)}</p>` : ''}<h3${ed(e, 'title')}>${s.title || ''}</h3><p class="dpb-price"><strong>${esc(s.price || '')}</strong>${s.period ? `<span>${esc(s.period)}</span>` : ''}</p><ul>${(s.features || []).map(x => `<li>${x}</li>`).join('')}</ul><div class="dpb-buttons dpb-justify-stretch">${btn(s.buttonText, s.featured ? 'primary' : 'outline', e, 'buttonText')}</div></div>`,
    },
    team: {
      label: 'Team member', icon: '☺', group: 'Content', defaults: { mediaId: 0, name: 'Jordan Smith', role: 'Lead designer', text: '', links: [] },
      fields: [f.media('mediaId', 'Photo'), { k: 'links', t: 'lines', label: 'Links', help: 'One per line: Label|https://…' }],
      render: (s, e) => `<figure class="dpb-team-box">${s.mediaId ? `<div class="dpb-team-photo">${img(s)}</div>` : (e ? `<div class="dpb-team-photo">${placeholder('Photo', '☺')}</div>` : '')}<figcaption><h3${ed(e, 'name')}>${s.name || ''}</h3><p class="dpb-team-role"${ed(e, 'role')}>${s.role || ''}</p>${s.text || e ? `<p${ed(e, 'text')}>${s.text || ''}</p>` : ''}</figcaption></figure>`,
    },
    process: {
      label: 'Process steps', icon: '①', group: 'Content', defaults: { items: [{ title: 'Consult', text: 'We visit and measure.' }, { title: 'Design', text: 'Drawings and samples.' }, { title: 'Build', text: 'Made to order.' }, { title: 'Install', text: 'Fitted and finished.' }] },
      fields: [{ k: 'items', t: 'items', label: 'Steps', sub: [{ k: 'title', t: 'text', label: 'Step' }, { k: 'text', t: 'text', label: 'Text' }], add: () => ({ title: 'Step', text: '' }) }],
      render: (s, e) => `<ol class="dpb-process-box" style="--dp-cols:${Math.min(6, (s.items || []).length || 1)}">${(s.items || []).map((it, i) => `<li><h3${ed(e, `items.${i}.title`)}>${it.title || ''}</h3><p${ed(e, `items.${i}.text`)}>${it.text || ''}</p></li>`).join('')}</ol>`,
    },
    message: {
      label: 'Message box', icon: 'ℹ', group: 'Content', defaults: { style: 'info', title: 'Good to know', text: 'Showroom hours change on holidays.' },
      fields: [f.seg('style', 'Kind', [['info', 'Info'], ['success', 'Success'], ['warning', 'Warning'], ['error', 'Error']])],
      render: (s, e) => `<div class="dpb-message dpb-message-${s.style || 'info'}"><strong${ed(e, 'title')}>${s.title || ''}</strong><p${ed(e, 'text')}>${s.text || ''}</p></div>`,
    },
    countdown: {
      label: 'Countdown', icon: '⏱', group: 'Content', defaults: { date: '', label: 'Time left' },
      fields: [{ k: 'date', t: 'datetime', label: 'Until' }, f.text('label', 'Label', { help: 'Read out by screen readers.' })],
      render: s => `<div class="dpb-countdown-box">${['Days', 'Hours', 'Minutes', 'Seconds'].map(u => `<div><strong>00</strong><span>${u}</span></div>`).join('')}</div>${s.date ? '' : '<p class="muted small">Choose the date in the inspector.</p>'}`,
    },
    map: {
      label: 'Map', icon: '⌖', group: 'Media', defaults: { address: '', zoom: 14, height: 400 },
      fields: [f.text('address', 'Address', { placeholder: '123 Main St, Anytown' }), f.range('zoom', 'Zoom', 3, 20, 1, ''), f.range('height', 'Height', 200, 800, 10, 'px')],
      render: s => s.address ? `<div class="dpb-dynamic" style="min-height:${Math.min(240, Number(s.height) || 400)}px"><strong>Map</strong><span>${esc(s.address)} (Google Maps, shown on the page)</span></div>` : placeholder('Enter the address in the inspector', '⌖'),
    },
  };
  const ELEMENT_ADVANCED = [
    f.seg('space', 'Space below', [['none', 'None'], ['s', 'S'], ['m', 'M'], ['l', 'L']], { def: 'm' }),
    f.toggle('hideMobile', 'Hide on phones'), f.toggle('hideDesktop', 'Hide on larger screens'),
    f.text('anchor', 'Anchor', { placeholder: 'pricing', help: 'Lets links jump here: /page/#pricing' }), f.text('class', 'CSS classes'),
  ];
  const LAYOUTS = [[12], [6, 6], [4, 4, 4], [3, 3, 3, 3], [8, 4], [4, 8], [3, 6, 3], [9, 3], [3, 9]];
  const SECTION_FIELDS = [
    { k: '_layout', t: 'layout', label: 'Columns' },
    f.seg('width', 'Width', [['normal', 'Content'], ['wide', 'Wide'], ['full', 'Full'], ['edge', 'Edge to edge']], { def: 'normal', help: 'Full: the background spans the window, the content keeps the site\'s width.' }),
    f.seg('padding', 'Padding', [['none', '0'], ['s', 'S'], ['m', 'M'], ['l', 'L'], ['xl', 'XL']], { def: 'm' }),
    f.seg('minHeight', 'Height', [['none', 'Auto'], ['s', 'S'], ['m', 'M'], ['l', 'L'], ['screen', 'Screen']], { def: 'none' }),
    f.seg('valign', 'Vertical alignment', [['top', 'Top'], ['center', 'Middle'], ['bottom', 'Bottom'], ['stretch', 'Stretch']]),
    f.seg('gap', 'Space between columns', [['none', '0'], ['s', 'S'], ['m', 'M'], ['l', 'L']], { def: 'm' }),
    f.color('background', 'Background'), f.color('background2', 'Fade to', { showIf: s => !!s.background, help: 'A second colour makes a gradient.' }),
    f.range('angle', 'Fade direction', 0, 360, 15, '°', { showIf: s => !!s.background && !!s.background2 }),
    f.color('textColor', 'Text colour'),
    f.media('bgImage', 'Background image'), f.range('overlay', 'Darken the image', 0, 90, 5, '%', { showIf: s => !!s.bgImage }),
    f.toggle('parallax', 'The image stays while the page scrolls (parallax)', { showIf: s => !!s.bgImage }),
    f.seg('overlap', 'Pull up over the section above', [['none', 'No'], ['s', 'S'], ['m', 'M'], ['l', 'L']], { def: 'none' }),
    f.toggle('box', 'A raised box (white, with a shadow)'),
    f.seg('align', 'Align the content', [['', 'Auto'], ['left', 'Left'], ['center', 'Centre'], ['right', 'Right']], { help: 'Text and buttons that don\'t set their own alignment.' }),
    f.seg('stack', 'Stack the columns', [['mobile', 'On phones'], ['tablet', 'On tablets'], ['never', 'Never']]),
    f.toggle('reverse', 'Reverse the order when stacked'),
    f.toggle('hideMobile', 'Hide on phones'), f.toggle('hideDesktop', 'Show on phones only'),
    f.text('anchor', 'Anchor', { placeholder: 'features' }), f.text('class', 'CSS classes'),
  ];
  const COLUMN_FIELDS = [
    f.sel('span', 'Width', Array.from({ length: 12 }, (_, i) => [i + 1, `${i + 1} of 12${{ 3: ' (¼)', 4: ' (⅓)', 6: ' (½)', 8: ' (⅔)', 9: ' (¾)', 12: ' (all)' }[i + 1] || ''}`])),
    f.seg('valign', 'Content', [['top', 'Top'], ['center', 'Middle'], ['bottom', 'Bottom']]),
    f.seg('align', 'Align the content', [['', 'Auto'], ['left', 'Left'], ['center', 'Centre'], ['right', 'Right']]),
    f.color('background', 'Background'), f.color('textColor', 'Text colour'),
    f.media('bgImage', 'Background image'), f.range('overlay', 'Darken the image', 0, 90, 5, '%', { showIf: s => !!s.bgImage }),
    f.toggle('zoom', 'The image grows slowly while hovered', { showIf: s => !!s.bgImage }),
    f.color('frame', 'Frame inside the edge', { help: 'A thin line drawn just inside the column.' }),
    f.seg('padding', 'Padding', [['', 'Auto'], ['none', '0'], ['s', 'S'], ['m', 'M'], ['l', 'L'], ['xl', 'XL']]),
    f.text('class', 'CSS classes'),
  ];
  const GROUPS = ['Text', 'Media', 'Content', 'Site content', 'Layout', 'Dynamic', 'Advanced'];

  // ------------------------------------------------------------------ the layout

  const el = (type, settings = {}) => ({ id: uid(), type, settings: Object.assign(clone(TYPES[type].defaults), settings) });
  const col = (span, elements = []) => ({ id: uid(), settings: { span }, elements });
  const section = (spans, settings = {}, columns) => ({ id: uid(), settings: Object.assign({ width: 'normal', padding: 'm' }, settings), columns: columns || spans.map(s => col(s)) });

  // Ready-made sections (several make one template).
  const TEMPLATES = [
    { name: 'Hero', icon: '◆', make: () => [section([12], { width: 'full', padding: 'xl', background: '#14213d', textColor: '#ffffff', minHeight: 'm', valign: 'center' }, [col(12, [
      el('heading', { text: 'A headline that says what you do', level: 1, align: 'center' }),
      el('text', { html: '<p>One or two sentences on who it is for and why it is better.</p>', size: 'l', align: 'center' }),
      el('button', { text: 'Get started', url: '/contact/', text2: 'Learn more', url2: '#features', style2: 'outline', align: 'center', size: 'l' })])])] },
    { name: 'Hero with image', icon: '◧', make: () => [section([6, 6], { padding: 'l', valign: 'center', width: 'wide' }, [
      col(6, [el('heading', { text: 'Show and tell', level: 1 }), el('text', { html: '<p>Explain the idea next to a picture of it.</p>', size: 'l' }), el('button', { text: 'Start now', text2: 'See pricing', style2: 'outline' })]),
      col(6, [el('image')])])] },
    { name: 'Three features', icon: '⋯', make: () => [
      section([12], { padding: 's' }, [col(12, [el('heading', { text: 'Why people choose us', align: 'center' }), el('text', { html: '<p>Three reasons, short and specific.</p>', align: 'center' })])]),
      section([4, 4, 4], { padding: 's', anchor: 'features' }, [
        col(4, [el('feature', { icon: '⚡', title: 'Fast' })]), col(4, [el('feature', { icon: '🔒', title: 'Secure' })]), col(4, [el('feature', { icon: '💬', title: 'Supported' })])])] },
    { name: 'Image and text', icon: '◨', make: () => [section([6, 6], { valign: 'center' }, [
      col(6, [el('image')]), col(6, [el('heading', { text: 'Tell the story' }), el('text'), el('list'), el('button', { style: 'outline' })])])] },
    { name: 'Cards', icon: '▤', make: () => [section([4, 4, 4], { valign: 'stretch' }, [col(4, [el('card')]), col(4, [el('card')]), col(4, [el('card')])])] },
    { name: 'Numbers', icon: '#', make: () => [section([3, 3, 3, 3], { background: '#f1f3f9', padding: 'l', width: 'full' }, [
      col(3, [el('stat', { number: '12', suffix: 'k', label: 'customers' })]), col(3, [el('stat', { number: '98', suffix: '%', label: 'stay a second year' })]),
      col(3, [el('stat', { number: '4.9', label: 'average rating' })]), col(3, [el('stat', { number: '24', suffix: '/7', label: 'support' })])])] },
    { name: 'Testimonials', icon: '💬', make: () => [section([6, 6], { valign: 'stretch' }, [col(6, [el('testimonial')]), col(6, [el('testimonial', { name: 'Sam Lee', role: 'Founder' })])])] },
    { name: 'FAQ', icon: '?', make: () => [section([12], {}, [col(12, [el('heading', { text: 'Questions people ask' }), el('accordion')])])] },
    { name: 'Call to action', icon: '📣', make: () => [section([12], { padding: 'l' }, [col(12, [el('cta')])])] },
    { name: 'Hero slider', icon: '◫', make: () => [section([12], { width: 'edge', padding: 'none' }, [col(12, [el('slider')])])] },
    { name: 'Hero with a raised box', icon: '▭', make: () => [
      section([12], { width: 'full', padding: 'xl', background: '#14213d', textColor: '#ffffff', minHeight: 'm', valign: 'center' }, [col(12, [el('heading', { text: 'Design and renovation', level: 1, align: 'center' })])]),
      section([12], { overlap: 'l', box: true, padding: 'l' }, [col(12, [el('heading', { text: 'A clear promise', align: 'center' }), el('text', { html: '<p>What you do, for whom, and why it is better.</p>', align: 'center' }), el('button', { align: 'center' })])])] },
    { name: 'Portfolio with filters', icon: '▤', make: () => [section([12], { width: 'wide' }, [col(12, [el('heading', { text: 'Our work', align: 'center' }), el('portfolio')])])] },
    { name: 'Portfolio carousel', icon: '⇆', make: () => [section([12], { width: 'full' }, [col(12, [el('heading', { text: 'Recent projects', align: 'center' }), el('portfolio', { type: 'carousel', columns: 3, filter: false, more: false, count: 9 })])])] },
    { name: 'Testimonials slider', icon: '❝', make: () => [section([12], { background: '#f6f4ef', width: 'full', padding: 'l' }, [col(12, [el('heading', { text: 'What clients say', align: 'center' }), el('testimonials')])])] },
    { name: 'Process', icon: '①', make: () => [section([12], {}, [col(12, [el('heading', { text: 'How it works', align: 'center' }), el('process')])])] },
    { name: 'Pricing', icon: '$', make: () => [section([4, 4, 4], { valign: 'stretch' }, [col(4, [el('pricing')]), col(4, [el('pricing', { title: 'Full kitchen', price: '$24,900', featured: true, badge: 'Most chosen' })]), col(4, [el('pricing', { title: 'Custom', price: 'Quote', period: '' })])])] },
    { name: 'Team', icon: '☺', make: () => [section([3, 3, 3, 3], {}, [col(3, [el('team')]), col(3, [el('team', { name: 'Alex Lee', role: 'Project manager' })]), col(3, [el('team', { name: 'Sam Patel', role: 'Installer' })]), col(3, [el('team', { name: 'Riley Chen', role: 'Showroom' })])])] },
    { name: 'Logos', icon: '◎', make: () => [section([12], { padding: 's' }, [col(12, [el('logos')])])] },
    { name: 'Blog posts', icon: '🗞', make: () => [section([12], {}, [col(12, [el('heading', { text: 'From the blog', align: 'center' }), el('posts')])])] },
  ];

  let doc = null;
  try { doc = JSON.parse(blocksInput.value || 'null'); } catch { doc = null; }
  if (!doc || !Array.isArray(doc.sections)) doc = null;

  const findEl = id => { for (const s of doc.sections) for (const c of s.columns) { const i = c.elements.findIndex(x => x.id === id); if (i >= 0) return { section: s, column: c, element: c.elements[i], index: i }; } return null; };
  const findCol = id => { for (const s of doc.sections) { const i = s.columns.findIndex(x => x.id === id); if (i >= 0) return { section: s, column: s.columns[i], index: i }; } return null; };
  const findSection = id => { const i = doc.sections.findIndex(x => x.id === id); return i >= 0 ? { section: doc.sections[i], index: i } : null; };
  const getPath = (o, path) => path.split('.').reduce((a, k) => a == null ? a : a[k], o);
  const setPath = (o, path, v) => { const ks = path.split('.'); const last = ks.pop(); const t = ks.reduce((a, k) => a[k], o); t[last] = v; };
  const renew = item => { item.id = uid(); (item.columns || []).forEach(c => { c.id = uid(); c.elements.forEach(e => { e.id = uid(); }); }); return item; };

  // ------------------------------------------------------------------ rendering

  function renderElement(e, editing) {
    const t = TYPES[e.type];
    const s = e.settings || {};
    const inner = t ? t.render(s, editing) : `<div class="dpb-dynamic"><strong>${esc(e.type)}</strong><span>Shown by a plugin</span></div>`;
    const cls = ['dpb-el', 'dpb-el-' + e.type, s.hideMobile ? 'dpb-hide-mobile' : '', s.hideDesktop ? 'dpb-hide-desktop' : '', s.space && s.space !== 'm' ? 'dpb-space-' + s.space : '', s.class || ''].filter(Boolean).join(' ');
    if (!editing) return inner ? `<div class="${esc(cls)}">${inner}</div>` : '';
    return `<div class="dpb-el-wrap${sel.id === e.id ? ' is-selected' : ''}${s.hideMobile || s.hideDesktop ? ' is-partly-hidden' : ''}" data-el="${e.id}">
      <div class="dpb-tools dpb-el-tools"><span class="dpb-handle" draggable="true" title="Drag to move">⠿ ${esc(t ? t.label : e.type)}</span><button type="button" data-act="up" title="Move up">↑</button><button type="button" data-act="down" title="Move down">↓</button><button type="button" data-act="dup" title="Duplicate (Ctrl+D)">⧉</button><button type="button" data-act="del" title="Delete (Del)">✕</button></div>
      <div class="${esc(cls)}">${inner}</div></div>`;
  }

  function sectionAttrs(s) {
    const st = s.settings || {};
    const cls = ['dpb-section', 'dpb-w-' + (st.width || 'normal'), 'dpb-pad-' + (st.padding || 'm'), 'dpb-valign-' + (st.valign || 'top'), 'dpb-stack-' + (st.stack || 'mobile')];
    const style = [];
    if (st.background) { style.push('--dpb-bg:' + st.background); cls.push('dpb-filled'); }
    if (st.textColor) style.push('--dpb-fg:' + st.textColor);
    if (st.bgImage && st.bgImageSrc) { cls.push('dpb-has-image', 'dpb-filled'); style.push(`--dpb-image:url('${st.bgImageSrc}')`, '--dpb-overlay:' + ((Number(st.overlay ?? 40)) / 100)); }
    if (st.minHeight && st.minHeight !== 'none') cls.push('dpb-min-' + st.minHeight);
    if (st.reverse) cls.push('dpb-reverse');
    if (st.background && st.background2) { cls.push('dpb-gradient'); style.push('--dpb-bg2:' + st.background2, '--dpb-angle:' + (Number(st.angle ?? 135) % 360) + 'deg'); }
    if (st.overlap && st.overlap !== 'none') cls.push('dpb-overlap-' + st.overlap);
    if (st.box) cls.push('dpb-boxed');
    if (st.align) cls.push('dpb-align-' + st.align);
    if (st.hideMobile || st.hideDesktop) cls.push('dpb-partly-hidden');
    if (st.class) cls.push(st.class);
    return ` class="${esc(cls.join(' '))}"${style.length ? ` style="${esc(style.join(';'))}"` : ''}`;
  }

  function renderColumn(c, editing) {
    const st = c.settings || {};
    const style = ['--dpb-span:' + (st.span || 12)];
    const cls = ['dpb-col', 'dpb-col-' + (st.valign || 'top')];
    if (st.background) { style.push('--dpb-col-bg:' + st.background); cls.push('dpb-col-filled'); }
    if (st.textColor) style.push('--dpb-fg:' + st.textColor);
    if (st.bgImage && st.bgImageSrc) { cls.push('dpb-col-image'); style.push(`--dpb-col-image:url('${st.bgImageSrc}')`, '--dpb-overlay:' + ((Number(st.overlay) || 0) / 100)); if (st.zoom) cls.push('dpb-col-zoom'); }
    if (st.frame) { cls.push('dpb-col-framed'); style.push('--dpb-frame:' + st.frame); }
    if (st.padding) cls.push('dpb-col-pad-' + st.padding);
    if (st.align) cls.push('dpb-align-' + st.align);
    const els = c.elements.map(e => renderElement(e, editing)).join('');
    const add = editing ? `<button type="button" class="dpb-add-here${c.elements.length ? '' : ' is-empty'}" data-add-to="${c.id}" title="Add an element here">+${c.elements.length ? '' : ' Add an element'}</button>` : '';
    return `<div class="${esc(cls.join(' '))}${editing && sel.id === c.id ? ' is-selected' : ''}" style="${esc(style.join(';'))}"${editing ? ` data-col="${c.id}"` : ''}>${els}${add}</div>`;
  }

  function renderSection(s, editing, i) {
    const body = `<section${sectionAttrs(s)}><div class="dpb-inner"><div class="dpb-row dpb-gap-${s.settings?.gap || 'm'}">${s.columns.map(c => renderColumn(c, editing)).join('')}</div></div></section>`;
    if (!editing) return body;
    return `<div class="dpb-section-wrap${sel.id === s.id ? ' is-selected' : ''}" data-section="${s.id}">
      <div class="dpb-tools dpb-section-tools"><span class="dpb-handle" draggable="true" title="Drag to move">⠿ Section ${i + 1}</span><button type="button" data-act="settings" title="Section settings">⚙</button><button type="button" data-act="up" title="Move up">↑</button><button type="button" data-act="down" title="Move down">↓</button><button type="button" data-act="dup" title="Duplicate">⧉</button><button type="button" data-act="save" title="Save as a template">☆</button><button type="button" data-act="del" title="Delete">✕</button></div>
      ${body}</div>`;
  }

  /** The layout as the page shows it (the server's HTML has the real images, galleries, forms and posts). */
  const renderDoc = (editing) => doc.sections.map((s, i) => renderSection(s, editing, i)).join('\n');

  // ------------------------------------------------------------------ the editor's frame

  root.innerHTML = `
    <div class="dpb-bar" role="toolbar" aria-label="Page builder">
      <button type="button" class="btn small primary" data-library-toggle aria-expanded="false">＋ Add</button>
      <span class="dpb-sep"></span>
      <button type="button" class="btn small ghost" data-undo title="Undo (Ctrl+Z)" disabled>↶</button>
      <button type="button" class="btn small ghost" data-redo title="Redo (Ctrl+Shift+Z)" disabled>↷</button>
      <span class="dpb-sep"></span>
      <div class="dpb-devices" role="group" aria-label="Preview width">
        <button type="button" data-device="desktop" aria-pressed="true" title="Desktop">🖥</button><button type="button" data-device="tablet" aria-pressed="false" title="Tablet">▭</button><button type="button" data-device="mobile" aria-pressed="false" title="Phone">▯</button>
      </div>
      <span class="spacer"></span>
      <button type="button" class="btn small ghost" data-outline-toggle aria-pressed="false" title="Show the outlines of sections and columns">Outlines</button>
    </div>
    <div class="dpb-stage">
      <aside class="dpb-library" hidden aria-label="Add to the page">
        <div class="dpb-lib-head">
          <div class="dpb-lib-tabs" role="tablist"><button type="button" role="tab" data-lib-tab="elements" aria-selected="true">Elements</button><button type="button" role="tab" data-lib-tab="sections" aria-selected="false">Sections</button><button type="button" role="tab" data-lib-tab="saved" aria-selected="false">Saved</button></div>
          <input type="search" placeholder="Search" aria-label="Search the library" data-lib-search>
        </div>
        <div class="dpb-lib-body" data-lib-body></div>
        <p class="dpb-lib-foot muted small">Drag onto the page, or click to add after the selection.</p>
      </aside>
      <div class="dpb-canvas entry-content" data-canvas data-device="desktop"></div>
    </div>
    <div class="dpb-format" data-format hidden role="toolbar" aria-label="Text">
      <button type="button" data-fmt="bold" title="Bold (Ctrl+B)"><b>B</b></button><button type="button" data-fmt="italic" title="Italic (Ctrl+I)"><i>I</i></button><button type="button" data-fmt="link" title="Link (Ctrl+K)">🔗</button><button type="button" data-fmt="unlink" title="Remove the link">⛓</button>
      <span data-rich-only><button type="button" data-fmt="h3" title="Subheading">H</button><button type="button" data-fmt="ul" title="Bulleted list">•</button><button type="button" data-fmt="ol" title="Numbered list">1.</button><button type="button" data-fmt="p" title="Paragraph">¶</button></span>
      <button type="button" data-fmt="clear" title="Clear formatting">⌫</button>
    </div>`;
  const canvas = $('[data-canvas]', root);
  const library = $('.dpb-library', root);
  const libBody = $('[data-lib-body]', root);
  const indicator = document.createElement('div');
  indicator.className = 'dpb-indicator';
  indicator.hidden = true;
  const formatBar = $('[data-format]', root);

  let sel = { kind: null, id: null };
  let libTab = 'elements';
  let saved = [];

  function draw() { drawCanvas(); drawInspector(); }

  function drawCanvas() {
    if (!doc.sections.length) {
      canvas.innerHTML = `<div class="dpb-start"><h3>Start with a section</h3><p class="muted">Pick columns, or a ready-made section from the library.</p>
        <div class="dpb-layouts">${LAYOUTS.map((l, i) => `<button type="button" class="dpb-layout-btn" data-new-layout="${i}" title="${l.join(' + ')}">${l.map(n => `<span style="flex:${n}"></span>`).join('')}</button>`).join('')}</div>
        <button type="button" class="btn small" data-open-sections>Browse ready-made sections</button></div>`;
    } else {
      canvas.innerHTML = renderDoc(true) + `<div class="dpb-add-section"><span class="muted small">Add a section</span><div class="dpb-layouts">${LAYOUTS.map((l, i) => `<button type="button" class="dpb-layout-btn" data-new-layout="${i}" title="${l.join(' + ')}">${l.map(n => `<span style="flex:${n}"></span>`).join('')}</button>`).join('')}</div></div>`;
    }
    canvas.append(indicator);
  }

  // ------------------------------------------------------------------ history and output

  const undoStack = [];
  const redoStack = [];
  let last = JSON.stringify(doc);
  function commit() {
    const now = JSON.stringify(doc);
    if (now === last) return;
    undoStack.push(last);
    if (undoStack.length > 150) undoStack.shift();
    redoStack.length = 0;
    last = now;
    output();
    updateHistoryButtons();
  }
  const commitSoon = debounce(commit, 600);
  function restore(json) {
    doc = JSON.parse(json);
    last = json;
    if (sel.id && !findEl(sel.id) && !findCol(sel.id) && !findSection(sel.id)) sel = { kind: null, id: null };
    draw();
    output();
    updateHistoryButtons();
  }
  function undo() { commitSoon.flush(); if (!undoStack.length) return; redoStack.push(last); restore(undoStack.pop()); }
  function redo() { if (!redoStack.length) return; undoStack.push(last); restore(redoStack.pop()); }
  function updateHistoryButtons() {
    $('[data-undo]', root).disabled = !undoStack.length;
    $('[data-redo]', root).disabled = !redoStack.length;
  }
  const output = debounce(() => {
    blocksInput.value = JSON.stringify(doc);
    source.value = renderDoc(false);
    source.dispatchEvent(new Event('input', { bubbles: true }));
  }, 250);
  const change = (redraw = true) => { if (redraw) draw(); commit(); };

  // ------------------------------------------------------------------ editing operations

  function select(kind, id, focusInspector = false) {
    sel = { kind, id };
    $$('.is-selected', canvas).forEach(n => n.classList.remove('is-selected'));
    const node = kind === 'element' ? $(`[data-el="${id}"]`, canvas) : kind === 'column' ? $(`[data-col="${id}"]`, canvas) : kind === 'section' ? $(`[data-section="${id}"]`, canvas) : null;
    node?.classList.add('is-selected');
    drawInspector();
    if (focusInspector) inspectorBox?.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
  }

  /** Where a new element goes: after the selected one, at the end of the selected column or section, else a new section. */
  function insertTarget() {
    if (sel.kind === 'element') { const f0 = findEl(sel.id); if (f0) return { column: f0.column, index: f0.index + 1 }; }
    if (sel.kind === 'column') { const f1 = findCol(sel.id); if (f1) return { column: f1.column, index: f1.column.elements.length }; }
    if (sel.kind === 'section') { const f2 = findSection(sel.id); if (f2) { const c = f2.section.columns[0]; return { column: c, index: c.elements.length }; } }
    return null;
  }

  function addElement(type, target) {
    const e = el(type);
    let t = target || insertTarget();
    if (!t) { const s = section([12]); doc.sections.push(s); t = { column: s.columns[0], index: 0 }; }
    t.column.elements.splice(t.index, 0, e);
    sel = { kind: 'element', id: e.id };
    change();
    focusFirstEditable(e.id);
    if (TYPES[type].fields.some(x => x.t === 'media' || x.t === 'gallery') && !e.settings.mediaId) setTimeout(() => $('[data-insp-media]', inspectorBox)?.click(), 50);
  }

  function addSections(sections, index = doc.sections.length) {
    doc.sections.splice(index, 0, ...sections);
    sel = { kind: 'section', id: sections[0].id };
    change();
    $(`[data-section="${sections[0].id}"]`, canvas)?.scrollIntoView({ block: 'center', behavior: 'smooth' });
  }

  function focusFirstEditable(id) {
    requestAnimationFrame(() => {
      const n = $(`[data-el="${id}"] [data-edit]`, canvas);
      if (!n) return;
      n.focus();
      const r = document.createRange();
      r.selectNodeContents(n);
      r.collapse(false);
      getSelection().removeAllRanges();
      getSelection().addRange(r);
    });
  }

  function act(kind, id, what) {
    if (kind === 'element') {
      const found = findEl(id);
      if (!found) return;
      const list = found.column.elements;
      const i = found.index;
      if (what === 'up' || what === 'down') {
        const j = what === 'up' ? i - 1 : i + 1;
        if (j >= 0 && j < list.length) [list[i], list[j]] = [list[j], list[i]];
        else {
          // Past the end of the column: into the neighbouring one.
          const cols = doc.sections.flatMap(s => s.columns);
          const ci = cols.indexOf(found.column) + (what === 'up' ? -1 : 1);
          if (ci < 0 || ci >= cols.length) return;
          list.splice(i, 1);
          if (what === 'up') cols[ci].elements.push(found.element); else cols[ci].elements.unshift(found.element);
        }
      } else if (what === 'dup') {
        const copy = clone(found.element);
        copy.id = uid();
        list.splice(i + 1, 0, copy);
        sel = { kind: 'element', id: copy.id };
      } else if (what === 'del') {
        list.splice(i, 1);
        sel = list[Math.min(i, list.length - 1)] ? { kind: 'element', id: list[Math.min(i, list.length - 1)].id } : { kind: 'column', id: found.column.id };
      }
    } else if (kind === 'section') {
      const found = findSection(id);
      if (!found) return;
      const i = found.index;
      if (what === 'up' && i > 0) [doc.sections[i - 1], doc.sections[i]] = [doc.sections[i], doc.sections[i - 1]];
      else if (what === 'down' && i < doc.sections.length - 1) [doc.sections[i + 1], doc.sections[i]] = [doc.sections[i], doc.sections[i + 1]];
      else if (what === 'dup') { const copy = renew(clone(found.section)); doc.sections.splice(i + 1, 0, copy); sel = { kind: 'section', id: copy.id }; }
      else if (what === 'del') {
        const count = found.section.columns.reduce((n, c) => n + c.elements.length, 0);
        if (count && !confirm(`Delete this section and its ${count} element${count === 1 ? '' : 's'}?`)) return;
        doc.sections.splice(i, 1);
        sel = { kind: null, id: null };
      } else if (what === 'settings') { select('section', id, true); return; }
      else if (what === 'save') { saveTemplate(found.section); return; }
    }
    change();
  }

  function setLayout(sectionObj, spans) {
    const cols = sectionObj.columns;
    while (cols.length > spans.length) {
      const gone = cols.pop();
      cols[cols.length - 1].elements.push(...gone.elements);
    }
    while (cols.length < spans.length) cols.push(col(12));
    cols.forEach((c, i) => { c.settings.span = spans[i]; });
  }

  // ------------------------------------------------------------------ canvas events

  canvas.addEventListener('click', e => {
    const t = e.target;
    const layoutBtn = t.closest('[data-new-layout]');
    if (layoutBtn) { addSections([section(LAYOUTS[Number(layoutBtn.dataset.newLayout)])]); return; }
    if (t.closest('[data-open-sections]')) { openLibrary('sections'); return; }
    const addHere = t.closest('[data-add-to]');
    if (addHere) { const c = findCol(addHere.dataset.addTo); select('column', c.column.id); openLibrary('elements'); return; }
    const tool = t.closest('[data-act]');
    if (tool) {
      e.preventDefault();
      const elWrap = tool.closest('[data-el]');
      const secWrap = tool.closest('[data-section]');
      if (tool.closest('.dpb-el-tools') && elWrap) act('element', elWrap.dataset.el, tool.dataset.act);
      else if (secWrap) act('section', secWrap.dataset.section, tool.dataset.act);
      return;
    }
    const codeBtn = t.closest('[data-code-open]');
    if (codeBtn) { const w = codeBtn.closest('[data-el]'); if (sel.id !== w.dataset.el) select('element', w.dataset.el); openCode(w.dataset.el); return; }
    if (t.closest('a')) e.preventDefault();
    const elWrap = t.closest('[data-el]');
    if (elWrap) { if (sel.id !== elWrap.dataset.el) select('element', elWrap.dataset.el); pointInspector(t); return; }
    const colNode = t.closest('[data-col]');
    if (colNode) { select('column', colNode.dataset.col); return; }
    const secNode = t.closest('[data-section]');
    if (secNode) select('section', secNode.dataset.section);
  });

  canvas.addEventListener('dblclick', e => { const box = e.target.closest('.dpb-code-box'); if (box) openCode(box.closest('[data-el]').dataset.el); });

  // A button or an image clicked on the canvas: its link or image field in the inspector, brought into view.
  function pointInspector(t) {
    if (!inspectorBox) return;
    let field = null;
    const b = t.closest('.dpb-btn, .dpb-more');
    const item = /^items\.(\d+)\./.exec(b?.dataset.edit || '');
    if (item) field = $(`[data-item="${item[1]}"][data-sub="url"]`, inspectorBox)?.closest('.dpb-item');
    else if (b) field = $(`[data-field="${/2$/.test(b.dataset.edit || '') ? 'url2' : 'url'}"]`, inspectorBox);
    else if (t.closest('img, .dpb-ph, .dpb-video-ph')) field = $('[data-insp-media], [data-item-media], [data-gallery-add]', inspectorBox)?.closest('.dpb-field, .dpb-item');
    if (!field) return;
    field.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
    field.classList.remove('is-pointed');
    void field.offsetWidth; // restarts the highlight
    field.classList.add('is-pointed');
  }

  // The code of an HTML or code element, in a dialog rather than spread over the canvas.
  const codeDialog = document.createElement('dialog');
  codeDialog.className = 'picker dpb-code-dialog';
  codeDialog.setAttribute('aria-label', 'Code');
  codeDialog.innerHTML = `<form method="dialog" class="picker-inner"><header><h2 data-code-title>Code</h2><span class="spacer"></span><button class="btn small ghost" value="cancel">Cancel</button><button class="btn small primary" value="save">Save</button></header><p class="muted small" data-code-help></p><textarea class="mono dpb-code-area" spellcheck="false" aria-label="Code" data-code-text></textarea></form>`;
  document.body.append(codeDialog);
  const codeText = $('[data-code-text]', codeDialog);
  let codeFor = null;
  function openCode(id) {
    const found = findEl(id);
    if (!found) return;
    codeFor = id;
    const isHtml = found.element.type === 'html';
    $('[data-code-title]', codeDialog).textContent = isHtml ? 'HTML code' : 'Code block';
    $('[data-code-help]', codeDialog).textContent = isHtml ? 'Shown on the page as written: shortcodes work, scripts run. Check it before publishing.' : 'Shown on the page as code, the way it is written here.';
    codeText.value = found.element.settings.code || '';
    codeDialog.returnValue = '';
    codeDialog.showModal();
    codeText.focus();
    codeText.setSelectionRange(0, 0);
    codeText.scrollTop = 0;
  }
  // Saved when Save is pressed (not on the dialog's close event, which the browser may deliver later).
  function saveCode() {
    const found = codeFor && findEl(codeFor);
    if (!found || found.element.settings.code === codeText.value) return;
    found.element.settings.code = codeText.value;
    change();
  }
  $('form', codeDialog).addEventListener('submit', e => { if (e.submitter?.value === 'save') saveCode(); });
  codeText.addEventListener('keydown', e => {
    if (e.key === 'Tab' && !e.shiftKey) { e.preventDefault(); codeText.setRangeText('  ', codeText.selectionStart, codeText.selectionEnd, 'end'); }
    else if ((e.ctrlKey || e.metaKey) && (e.key === 'Enter' || e.key.toLowerCase() === 's')) { e.preventDefault(); saveCode(); codeDialog.close('save'); }
  });

  // Typing on the canvas: the setting changes, the canvas stays as it is (the caret keeps its place).
  canvas.addEventListener('input', e => {
    const n = e.target.closest('[data-edit]');
    const wrap = n?.closest('[data-el]');
    if (!n || !wrap) return;
    const found = findEl(wrap.dataset.el);
    if (!found) return;
    setPath(found.element.settings, n.dataset.edit, n.hasAttribute('data-rich') ? tidy(n.innerHTML) : inlineHtml(n.innerHTML));
    // The same text in the inspector (a button's text) follows what is typed here.
    const mirror = inspectorBox && $(`[data-k="${n.dataset.edit}"]`, inspectorBox);
    if (mirror && mirror.type === 'text') mirror.value = getPath(found.element.settings, n.dataset.edit);
    commitSoon();
    output();
  });
  canvas.addEventListener('focusout', e => { if (e.target.closest?.('[data-edit]')) { commitSoon.flush(); setTimeout(hideFormat, 150); } });
  canvas.addEventListener('focusin', e => {
    const n = e.target.closest?.('[data-edit]');
    if (!n) return;
    const wrap = n.closest('[data-el]');
    if (wrap && sel.id !== wrap.dataset.el) select('element', wrap.dataset.el);
    showFormat(n);
  });
  canvas.addEventListener('keydown', e => {
    const n = e.target.closest?.('[data-edit]');
    if (!n) return;
    if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') { e.preventDefault(); format('link'); return; }
    if (e.key !== 'Enter' || n.hasAttribute('data-rich')) return;
    e.preventDefault();
    if (n.hasAttribute('data-list-item')) {
      // Enter in a list item: a new item after it; Backspace in an empty one removes it (below).
      const found = findEl(n.closest('[data-el]').dataset.el);
      const i = Number(n.dataset.edit.split('.')[1]);
      found.element.settings.items.splice(i + 1, 0, '');
      change();
      requestAnimationFrame(() => $(`[data-el="${found.element.id}"] [data-edit="items.${i + 1}"]`, canvas)?.focus());
    } else if (e.shiftKey) document.execCommand('insertLineBreak');
  });
  canvas.addEventListener('keydown', e => {
    const n = e.target.closest?.('[data-list-item]');
    if (!n || e.key !== 'Backspace' || n.textContent.length) return;
    const found = findEl(n.closest('[data-el]').dataset.el);
    const i = Number(n.dataset.edit.split('.')[1]);
    if (found.element.settings.items.length <= 1) return;
    e.preventDefault();
    found.element.settings.items.splice(i, 1);
    change();
    requestAnimationFrame(() => { const prev = $(`[data-el="${found.element.id}"] [data-edit="items.${Math.max(0, i - 1)}"]`, canvas); if (prev) { prev.focus(); placeCaretAtEnd(prev); } });
  });
  // Pasting keeps words and structure, not the other page's styling.
  canvas.addEventListener('paste', e => {
    const n = e.target.closest?.('[data-edit]');
    if (!n) return;
    e.preventDefault();
    const html = e.clipboardData.getData('text/html');
    const text = e.clipboardData.getData('text/plain');
    if (n.hasAttribute('data-rich') && html) document.execCommand('insertHTML', false, cleanHtml(html, true));
    else document.execCommand('insertText', false, text.replace(/\s*\n\s*/g, n.hasAttribute('data-rich') ? '\n' : ' '));
  });
  // A file dropped from the computer onto an image element: uploaded and used.
  canvas.addEventListener('dragover', e => { if (!state.drag && e.dataTransfer?.types?.includes('Files')) e.preventDefault(); });
  canvas.addEventListener('drop', async e => {
    if (!e.dataTransfer?.files?.length || state.drag) return;
    e.preventDefault();
    const wrap = e.target.closest('[data-el]');
    const found = wrap && findEl(wrap.dataset.el);
    if (!found || !['image', 'card', 'feature', 'testimonial'].includes(found.element.type)) { DP.toast('Drop an image file on an image, card, feature or testimonial.', 'ok'); return; }
    try {
      const fd = new FormData();
      fd.append('file', e.dataTransfer.files[0]);
      fd.append('_csrf', DP.csrf);
      const items = (await DP.api('media.upload', fd)).items;
      const m = items.find(x => !x.error);
      if (!m) { DP.toast(items[0]?.error || 'The upload failed.', 'bad'); return; }
      Object.assign(found.element.settings, { mediaId: m.id, mediaIdSrc: m.thumb, alt: found.element.settings.alt || '' });
      change();
    } catch (err) { DP.toast(err.message, 'bad'); }
  });

  function placeCaretAtEnd(n) { const r = document.createRange(); r.selectNodeContents(n); r.collapse(false); getSelection().removeAllRanges(); getSelection().addRange(r); }
  const tidy = html => html.replace(/&nbsp;/g, ' ').replace(/<br>(<\/p>)/g, '$1').replace(/<p><\/p>/g, '').trim();
  const inlineHtml = html => cleanHtml(html, false).replace(/&nbsp;/g, ' ').replace(/<br>$/, '');
  const htmlToText = html => {
    const d = document.createElement('div');
    d.innerHTML = String(html).replace(/<\/p>\s*<p>/gi, '\n\n').replace(/<br\s*\/?>/gi, '\n');
    return d.textContent.trim();
  };
  const textToHtml = text => text.trim() ? text.trim().split(/\n{2,}/).map(p => `<p>${esc(p).replace(/\n/g, '<br>')}</p>`).join('') : '';
  // What a stored layout says is taken as text and simple formatting only (what the canvas would let one type).
  function sanitizeDoc(d) {
    const RICH = new Set(['html']);
    const RAW = new Set(['code', 'url', 'url2', 'link', 'icon', 'anchor', 'class']);
    for (const s of d.sections) for (const c of s.columns || []) for (const e of c.elements || []) {
      const st = e.settings || (e.settings = {});
      for (const [k, v] of Object.entries(st)) {
        if (typeof v === 'string' && v.includes('<') && !RAW.has(k) && !k.endsWith('Src')) st[k] = cleanHtml(v, RICH.has(k));
        if (Array.isArray(v)) v.forEach((it, i) => {
          if (typeof it === 'string' && it.includes('<')) v[i] = cleanHtml(it, false);
          else if (it && typeof it === 'object') for (const [ik, iv] of Object.entries(it)) if (typeof iv === 'string' && iv.includes('<')) it[ik] = cleanHtml(iv, ik === 'text');
        });
      }
    }
    return d;
  }

  // What may stay of a style attribute (as the server keeps it): text-align on blocks, a colour on anything.
  const BLOCK_TAGS = new Set(['P', 'H1', 'H2', 'H3', 'H4', 'H5', 'H6', 'LI', 'UL', 'OL', 'BLOCKQUOTE']);
  const safeStyle = n => {
    const out = [];
    const ta = n.style.textAlign;
    if (ta && BLOCK_TAGS.has(n.tagName) && /^(left|center|right|justify)$/.test(ta)) out.push('text-align:' + ta);
    const c = n.style.color;
    if (c && /^(#[0-9a-f]{3,8}|rgba?\([0-9., %/]+\))$/i.test(c)) out.push('color:' + c);
    return out.join(';');
  };
  function cleanHtml(html, rich) {
    const d = new DOMParser().parseFromString(html, 'text/html');
    const allowed = new Set(['STRONG', 'B', 'EM', 'I', 'U', 'S', 'A', 'BR', 'CODE', 'MARK', 'SUB', 'SUP', 'SMALL', 'SPAN'].concat(rich ? ['P', 'UL', 'OL', 'LI', 'H1', 'H2', 'H3', 'H4', 'H5', 'H6', 'BLOCKQUOTE'] : []));
    const walk = node => {
      for (const c of [...node.children]) {
        walk(c);
        const st = allowed.has(c.tagName) ? safeStyle(c) : '';
        if (!allowed.has(c.tagName) || (c.tagName === 'SPAN' && !st)) { c.replaceWith(...c.childNodes); continue; }
        for (const a of [...c.attributes]) if (!(c.tagName === 'A' && ['href', 'target'].includes(a.name))) c.removeAttribute(a.name);
        if (st) c.setAttribute('style', st);
        if (c.tagName === 'A' && /^\s*(javascript|data):/i.test(c.getAttribute('href') || '')) c.removeAttribute('href');
      }
    };
    walk(d.body);
    return d.body.innerHTML.replace(/<b>/g, '<strong>').replace(/<\/b>/g, '</strong>').replace(/<i>/g, '<em>').replace(/<\/i>/g, '</em>');
  }

  // ------------------------------------------------------------------ the text toolbar

  let formatTarget = null;
  function showFormat(n) {
    formatTarget = n;
    $('[data-rich-only]', formatBar).hidden = !n.hasAttribute('data-rich');
    formatBar.hidden = false;
    const r = n.getBoundingClientRect();
    const box = root.getBoundingClientRect();
    formatBar.style.left = Math.max(0, Math.min(r.left - box.left, box.width - formatBar.offsetWidth)) + 'px';
    formatBar.style.top = Math.max(0, r.top - box.top - formatBar.offsetHeight - 6) + 'px';
  }
  function hideFormat() { if (!formatBar.contains(document.activeElement) && !document.activeElement?.closest?.('[data-edit]')) { formatBar.hidden = true; formatTarget = null; } }
  formatBar.addEventListener('mousedown', e => e.preventDefault());
  formatBar.addEventListener('click', e => { const b = e.target.closest('[data-fmt]'); if (b) format(b.dataset.fmt); });
  function format(cmd) {
    if (!formatTarget) return;
    formatTarget.focus();
    switch (cmd) {
      case 'bold': case 'italic': case 'unlink': document.execCommand(cmd); break;
      case 'link': {
        const href = prompt('Link to (https://… or /a-page/)', 'https://');
        if (href && !/^\s*(javascript|data):/i.test(href)) document.execCommand('createLink', false, href.trim());
        break;
      }
      case 'h3': document.execCommand('formatBlock', false, 'h3'); break;
      case 'p': document.execCommand('formatBlock', false, 'p'); break;
      case 'ul': document.execCommand('insertUnorderedList'); break;
      case 'ol': document.execCommand('insertOrderedList'); break;
      case 'clear': document.execCommand('removeFormat'); document.execCommand('unlink'); break;
    }
    formatTarget.dispatchEvent(new Event('input', { bubbles: true }));
  }
  window.addEventListener('scroll', () => { if (formatTarget) showFormat(formatTarget); }, { passive: true });

  // ------------------------------------------------------------------ drag and drop

  const state = { drag: null, drop: null };
  function startDrag(e, drag, ghost) {
    state.drag = drag;
    e.dataTransfer.effectAllowed = drag.kind.startsWith('new') ? 'copy' : 'move';
    e.dataTransfer.setData('text/plain', 'dpb');
    if (ghost) e.dataTransfer.setDragImage(ghost, 20, 16);
    root.classList.add('is-dragging');
  }
  function endDrag() {
    state.drag = null;
    state.drop = null;
    indicator.hidden = true;
    root.classList.remove('is-dragging');
    $$('.dpb-dragging', canvas).forEach(n => n.classList.remove('dpb-dragging'));
  }
  canvas.addEventListener('dragstart', e => {
    const h = e.target.closest?.('.dpb-handle');
    if (!h) return;
    const elWrap = h.closest('[data-el]');
    if (elWrap && h.closest('.dpb-el-tools')) { startDrag(e, { kind: 'el', id: elWrap.dataset.el }, elWrap); elWrap.classList.add('dpb-dragging'); return; }
    const secWrap = h.closest('[data-section]');
    if (secWrap) { startDrag(e, { kind: 'section', id: secWrap.dataset.section }, h); secWrap.classList.add('dpb-dragging'); }
  });
  canvas.addEventListener('dragend', endDrag);
  library.addEventListener('dragstart', e => {
    const tile = e.target.closest('[data-tile]');
    if (!tile) return;
    const kind = tile.dataset.kind;
    startDrag(e, kind === 'element' ? { kind: 'new-el', type: tile.dataset.tile } : { kind: 'new-section', tile: tile.dataset.tile, from: kind }, tile);
  });
  library.addEventListener('dragend', endDrag);

  canvas.addEventListener('dragover', e => {
    if (!state.drag) return;
    e.preventDefault();
    const box = canvas.getBoundingClientRect();
    const isElement = state.drag.kind === 'el' || state.drag.kind === 'new-el';
    const colNode = isElement ? e.target.closest('[data-col]') : null;
    if (colNode) {
      const wraps = $$(':scope > [data-el]', colNode).filter(n => n.dataset.el !== state.drag.id);
      let index = wraps.length;
      for (let i = 0; i < wraps.length; i++) {
        const r = wraps[i].getBoundingClientRect();
        if (e.clientY < r.top + r.height / 2) { index = i; break; }
      }
      const cr = colNode.getBoundingClientRect();
      const y = index < wraps.length ? wraps[index].getBoundingClientRect().top - 4 : (wraps.length ? wraps[wraps.length - 1].getBoundingClientRect().bottom + 4 : cr.top + 8);
      placeIndicator(cr.left - box.left, y - box.top + canvas.scrollTop, cr.width, false);
      state.drop = { kind: 'column', id: colNode.dataset.col, index, wraps: wraps.map(w => w.dataset.el) };
      return;
    }
    const secs = $$(':scope > [data-section]', canvas).filter(n => n.dataset.section !== state.drag.id);
    let index = secs.length;
    for (let i = 0; i < secs.length; i++) {
      const r = secs[i].getBoundingClientRect();
      if (e.clientY < r.top + r.height / 2) { index = i; break; }
    }
    const y = index < secs.length ? secs[index].getBoundingClientRect().top - 6 : (secs.length ? secs[secs.length - 1].getBoundingClientRect().bottom + 6 : box.top + 20);
    placeIndicator(8, y - box.top + canvas.scrollTop, box.width - 16, true);
    state.drop = { kind: 'section', index, order: secs.map(s => s.dataset.section) };
  });
  canvas.addEventListener('dragleave', e => { if (!canvas.contains(e.relatedTarget)) indicator.hidden = true; });
  canvas.addEventListener('drop', e => {
    if (!state.drag || !state.drop) return;
    e.preventDefault();
    const d = state.drag;
    const p = state.drop;
    endDrag();
    if (p.kind === 'column') {
      const target = findCol(p.id).column;
      // The index counted the column's elements without the one being moved.
      const before = p.wraps[p.index];
      if (d.kind === 'new-el') {
        const at = before ? target.elements.findIndex(x => x.id === before) : target.elements.length;
        addElement(d.type, { column: target, index: at < 0 ? target.elements.length : at });
        return;
      }
      const from = findEl(d.id);
      if (!from) return;
      from.column.elements.splice(from.index, 1);
      const at = before ? target.elements.findIndex(x => x.id === before) : target.elements.length;
      target.elements.splice(at < 0 ? target.elements.length : at, 0, from.element);
      sel = { kind: 'element', id: from.element.id };
      change();
      return;
    }
    // Between sections.
    const at = p.index < p.order.length ? doc.sections.findIndex(s => s.id === p.order[p.index]) : doc.sections.length;
    if (d.kind === 'section') {
      const from = findSection(d.id);
      doc.sections.splice(from.index, 1);
      const to = p.index < p.order.length ? doc.sections.findIndex(s => s.id === p.order[p.index]) : doc.sections.length;
      doc.sections.splice(to, 0, from.section);
      change();
    } else if (d.kind === 'new-section') addSections(makeTemplate(d.from, d.tile), at);
    else if (d.kind === 'new-el') { const s = section([12]); doc.sections.splice(at, 0, s); addElement(d.type, { column: s.columns[0], index: 0 }); }
    else if (d.kind === 'el') {
      const from = findEl(d.id);
      from.column.elements.splice(from.index, 1);
      const s = section([12]);
      s.columns[0].elements.push(from.element);
      doc.sections.splice(at, 0, s);
      sel = { kind: 'element', id: from.element.id };
      change();
    }
  });
  function placeIndicator(x, y, w, wide) {
    indicator.hidden = false;
    indicator.className = 'dpb-indicator' + (wide ? ' is-section' : '');
    Object.assign(indicator.style, { left: x + 'px', top: y + 'px', width: w + 'px' });
  }

  // ------------------------------------------------------------------ the library

  function openLibrary(tab) {
    if (tab) libTab = tab;
    library.hidden = false;
    $('[data-library-toggle]', root).setAttribute('aria-expanded', 'true');
    drawLibrary();
    $('[data-lib-search]', root).focus();
  }
  function closeLibrary() { library.hidden = true; $('[data-library-toggle]', root).setAttribute('aria-expanded', 'false'); }
  function makeTemplate(from, key) {
    if (from === 'saved') { const t = saved.find(x => x.id === key); return t ? t.sections.map(s => renew(clone(s))) : []; }
    return TEMPLATES[Number(key)].make();
  }
  function drawLibrary() {
    $$('[data-lib-tab]', root).forEach(b => b.setAttribute('aria-selected', String(b.dataset.libTab === libTab)));
    const q = $('[data-lib-search]', root).value.trim().toLowerCase();
    if (libTab === 'elements') {
      libBody.innerHTML = GROUPS.map(g => {
        const items = Object.entries(TYPES).filter(([k, t]) => t.group === g && (!q || t.label.toLowerCase().includes(q) || k.includes(q)));
        return items.length ? `<h4>${g}</h4><div class="dpb-tiles">${items.map(([k, t]) => `<button type="button" class="dpb-tile" draggable="true" data-tile="${k}" data-kind="element"><span class="dpb-tile-icon">${esc(t.icon)}</span>${esc(t.label)}</button>`).join('')}</div>` : '';
      }).join('') || '<p class="muted small">Nothing matches.</p>';
    } else if (libTab === 'sections') {
      libBody.innerHTML = `<div class="dpb-tiles wide">${TEMPLATES.map((t, i) => (!q || t.name.toLowerCase().includes(q)) ? `<button type="button" class="dpb-tile" draggable="true" data-tile="${i}" data-kind="sections"><span class="dpb-tile-icon">${esc(t.icon)}</span>${esc(t.name)}</button>` : '').join('')}</div>`;
    } else {
      libBody.innerHTML = saved.length
        ? `<div class="dpb-saved">${saved.filter(t => !q || t.name.toLowerCase().includes(q)).map(t => `<div class="dpb-saved-row"><button type="button" class="dpb-tile" draggable="true" data-tile="${esc(t.id)}" data-kind="saved"><span class="dpb-tile-icon">☆</span>${esc(t.name)}</button><button type="button" class="btn small ghost danger" data-delete-saved="${esc(t.id)}" title="Delete">✕</button></div>`).join('')}</div>`
        : '<p class="muted small">Sections you save (☆ on a section) appear here, for every page.</p>';
    }
  }
  library.addEventListener('click', async e => {
    const tab = e.target.closest('[data-lib-tab]');
    if (tab) { libTab = tab.dataset.libTab; if (libTab === 'saved') await loadSaved(); drawLibrary(); return; }
    const del = e.target.closest('[data-delete-saved]');
    if (del) {
      if (!confirm('Delete this saved section? Pages that used it keep their copy.')) return;
      try { saved = (await DP.api('builder.templates.delete', { id: del.dataset.deleteSaved })).items; drawLibrary(); } catch (err) { DP.toast(err.message, 'bad'); }
      return;
    }
    const tile = e.target.closest('[data-tile]');
    if (!tile) return;
    if (tile.dataset.kind === 'element') addElement(tile.dataset.tile);
    else {
      const f0 = sel.kind === 'section' ? findSection(sel.id) : sel.id ? (findEl(sel.id) || findCol(sel.id)) : null;
      const at = f0 ? doc.sections.indexOf(f0.section) + 1 : doc.sections.length;
      addSections(makeTemplate(tile.dataset.kind, tile.dataset.tile), at);
    }
  });
  $('[data-lib-search]', root).addEventListener('input', drawLibrary);
  $('[data-library-toggle]', root).addEventListener('click', () => library.hidden ? openLibrary() : closeLibrary());
  async function loadSaved() { try { saved = (await DP.api('builder.templates')).items || []; } catch { saved = []; } }
  async function saveTemplate(s) {
    const name = prompt('Name of the saved section', 'My section');
    if (!name) return;
    try {
      saved = (await DP.api('builder.templates.save', { name, sections: [s] })).items;
      DP.toast('Saved. It is in the library under Saved.');
    } catch (err) { DP.toast(err.message, 'bad'); }
  }

  // ------------------------------------------------------------------ the bar

  $('[data-undo]', root).addEventListener('click', undo);
  $('[data-redo]', root).addEventListener('click', redo);
  $$('[data-device]', root).forEach(b => b.addEventListener('click', () => {
    canvas.dataset.device = b.dataset.device;
    $$('[data-device]', root).forEach(x => x.setAttribute('aria-pressed', String(x === b)));
  }));
  $('[data-outline-toggle]', root).addEventListener('click', e => {
    const on = root.classList.toggle('show-outlines');
    e.currentTarget.setAttribute('aria-pressed', String(on));
    try { localStorage.setItem('dpb-outlines', on ? '1' : ''); } catch { /* private window */ }
  });
  try { if (localStorage.getItem('dpb-outlines')) { root.classList.add('show-outlines'); $('[data-outline-toggle]', root).setAttribute('aria-pressed', 'true'); } } catch { /* private window */ }

  let clipboard = null;
  document.addEventListener('keydown', e => {
    if (root.hidden || document.querySelector('dialog[open]')) return;
    const typing = e.target.closest?.('input, textarea, select, [contenteditable="true"]');
    const mod = e.ctrlKey || e.metaKey;
    if (mod && e.key.toLowerCase() === 'z' && !typing) { e.preventDefault(); e.shiftKey ? redo() : undo(); return; }
    if (mod && e.key.toLowerCase() === 'y' && !typing) { e.preventDefault(); redo(); return; }
    if (typing || !sel.id) return;
    const kind = sel.kind === 'element' ? 'element' : sel.kind === 'section' ? 'section' : null;
    if (!kind) return;
    if (e.key === 'Delete') { e.preventDefault(); act(kind, sel.id, 'del'); }
    else if (mod && e.key.toLowerCase() === 'd') { e.preventDefault(); act(kind, sel.id, 'dup'); }
    else if (mod && e.key.toLowerCase() === 'c' && kind === 'element') { clipboard = clone(findEl(sel.id).element); DP.toast('Copied. Ctrl+V pastes it after the selection.'); }
    else if (mod && e.key.toLowerCase() === 'v' && clipboard) { e.preventDefault(); const c = clone(clipboard); c.id = uid(); const t = insertTarget(); if (t) { t.column.elements.splice(t.index, 0, c); sel = { kind: 'element', id: c.id }; change(); } }
    else if (e.key === 'Escape') { select(null, null); closeLibrary(); }
    else if (e.altKey && (e.key === 'ArrowUp' || e.key === 'ArrowDown')) { e.preventDefault(); act(kind, sel.id, e.key === 'ArrowUp' ? 'up' : 'down'); }
  });

  // ------------------------------------------------------------------ the inspector

  function drawInspector() {
    if (!inspectorBox) return;
    let title = 'Page builder';
    let crumbs = [];
    let fields = [];
    let target = null;
    let extra = '';
    if (sel.kind === 'element') {
      const found = findEl(sel.id);
      if (found) {
        const t = TYPES[found.element.type];
        title = t ? t.label : found.element.type;
        target = found.element.settings;
        fields = t ? t.fields.concat([{ t: 'group', label: 'Advanced' }], ELEMENT_ADVANCED) : ELEMENT_ADVANCED;
        crumbs = [['section', found.section.id, 'Section ' + (doc.sections.indexOf(found.section) + 1)], ['column', found.column.id, 'Column ' + (found.section.columns.indexOf(found.column) + 1)]];
      }
    } else if (sel.kind === 'column') {
      const found = findCol(sel.id);
      if (found) {
        title = 'Column ' + (found.index + 1);
        target = found.column.settings;
        fields = COLUMN_FIELDS;
        crumbs = [['section', found.section.id, 'Section ' + (doc.sections.indexOf(found.section) + 1)]];
        extra = `<div class="row wrap"><button type="button" class="btn small" data-col-act="left"${found.index === 0 ? ' disabled' : ''}>← Move</button><button type="button" class="btn small" data-col-act="right"${found.index === found.section.columns.length - 1 ? ' disabled' : ''}>Move →</button><button type="button" class="btn small" data-col-act="add">＋ Column</button><button type="button" class="btn small danger" data-col-act="del"${found.section.columns.length < 2 ? ' disabled' : ''}>Delete</button></div>`;
      }
    } else if (sel.kind === 'section') {
      const found = findSection(sel.id);
      if (found) { title = 'Section ' + (found.index + 1); target = found.section.settings; fields = SECTION_FIELDS; }
    }
    if (!target) {
      inspectorBox.innerHTML = `<h2>Page builder</h2><p class="muted small">Select something on the page to change it. Drag the ⠿ handles to move elements and sections; type straight into text.</p>
        <p class="muted small"><kbd>Ctrl</kbd>+<kbd>Z</kbd> undo · <kbd>Ctrl</kbd>+<kbd>D</kbd> duplicate · <kbd>Del</kbd> delete · <kbd>Alt</kbd>+<kbd>↑↓</kbd> move · <kbd>Esc</kbd> deselect</p>`;
      return;
    }
    let html = `<div class="dpb-insp-head">${crumbs.length ? `<nav class="dpb-crumbs small">${crumbs.map(c => `<button type="button" class="linkish" data-crumb="${c[0]}:${c[1]}">${esc(c[2])}</button>`).join(' › ')} ›</nav>` : ''}<h2>${esc(title)}</h2></div>${extra}<div class="dpb-insp-fields">`;
    let open = true;
    for (const fd of fields) {
      if (fd.t === 'group') { html += `</div><details class="dpb-insp-more"><summary>${esc(fd.label)}</summary><div class="dpb-insp-fields">`; open = false; continue; }
      if (fd.showIf && !fd.showIf(target)) continue;
      html += fieldHtml(fd, target, sel.kind === 'section' ? findSection(sel.id).section : null);
    }
    html += open ? '</div>' : '</div></details>';
    inspectorBox.innerHTML = html;
    bindInspector(fields, target);
  }

  function fieldHtml(fd, s, sectionObj) {
    const id = 'dpb-f-' + fd.k.replace(/\W/g, '');
    const v = s[fd.k];
    const help = fd.help ? `<p class="help">${esc(fd.help)}</p>` : '';
    const wrap = (control, labelFor = true) => `<div class="field dpb-field" data-field="${esc(fd.k)}">${labelFor ? `<label for="${id}">${esc(fd.label)}</label>` : `<span class="dpb-label">${esc(fd.label)}</span>`}${control}${help}</div>`;
    switch (fd.t) {
      case 'text': return wrap(`<input id="${id}" type="text" value="${esc(v ?? '')}" placeholder="${esc(fd.placeholder || '')}" data-k="${fd.k}">`);
      case 'textarea': return wrap(`<textarea id="${id}" rows="3" data-k="${fd.k}">${esc(v ?? '')}</textarea>`);
      case 'code': return wrap(`<textarea id="${id}" rows="8" class="mono" spellcheck="false" data-k="${fd.k}">${esc(v ?? '')}</textarea>`);
      case 'lines': return wrap(`<textarea id="${id}" rows="5" data-k="${fd.k}" data-lines>${esc((v || []).map(x => String(x).replace(/<[^>]+>/g, '')).join('\n'))}</textarea>`);
      case 'number': return wrap(`<input id="${id}" type="number" value="${esc(v ?? '')}" data-k="${fd.k}" data-num>`);
      case 'range': return wrap(`<div class="dpb-range"><input id="${id}" type="range" min="${fd.min}" max="${fd.max}" step="${fd.step}" value="${esc(v ?? fd.min)}" data-k="${fd.k}" data-num><output>${esc(v ?? fd.min)}${fd.unit}</output></div>`);
      case 'select': return wrap(`<select id="${id}" data-k="${fd.k}"${fd.options.length && typeof fd.options[0][0] === 'number' ? ' data-num' : ''}>${fd.options.map(o => `<option value="${esc(o[0])}"${String(o[0]) === String(v ?? '') ? ' selected' : ''}>${esc(o[1])}</option>`).join('')}</select>`);
      case 'segmented': return wrap(`<div class="dpb-seg" role="radiogroup" aria-label="${esc(fd.label)}">${fd.options.map(o => `<button type="button" role="radio" aria-checked="${String(String(o[0]) === String(v ?? fd.def ?? fd.options[0][0]))}" data-seg="${fd.k}" data-value="${esc(o[0])}"${typeof o[0] === 'number' ? ' data-num' : ''}>${esc(o[1])}</button>`).join('')}</div>`, false);
      case 'toggle': return `<label class="switch dpb-field"><input type="checkbox" data-k="${fd.k}" data-bool${v ? ' checked' : ''}><span class="track"></span> ${esc(fd.label)}</label>`;
      case 'color': return wrap(`<div class="dpb-color"><input type="color" value="${/^#[0-9a-f]{6}$/i.test(v || '') ? v : '#3b5bdb'}" data-color-for="${fd.k}" aria-label="Pick"><input id="${id}" type="text" value="${esc(v || '')}" placeholder="Theme" data-k="${fd.k}"><button type="button" class="btn small ghost" data-clear-k="${fd.k}" title="Back to the theme's"${v ? '' : ' hidden'}>✕</button></div>${swatches(fd.k)}`);
      case 'media': return wrap(`<div class="dpb-media">${v && s[fd.k + 'Src'] ? `<img src="${esc(s[fd.k + 'Src'])}" alt="">` : '<div class="dpb-media-empty">No image</div>'}<div class="row wrap"><button type="button" class="btn small" data-insp-media="${fd.k}">${v ? 'Replace' : 'Choose image'}</button>${v ? `<button type="button" class="btn small ghost danger" data-clear-media="${fd.k}">Remove</button>` : ''}</div></div>`, false);
      case 'gallery': return wrap(`<div class="dpb-gallery-pick">${(s.mediaIdsSrc || []).map((src, i) => `<span class="dpb-thumb"><img src="${esc(src)}" alt=""><button type="button" data-gallery-remove="${i}" title="Remove">✕</button></span>`).join('')}<button type="button" class="dpb-thumb add" data-gallery-add title="Add an image">＋</button></div>`, false);
      case 'url': return wrap(`<input id="${id}" type="text" value="${esc(v ?? '')}" placeholder="/contact/ or https://…" list="dpb-pages" data-k="${fd.k}">`);
      case 'datetime': return wrap(`<input id="${id}" type="datetime-local" value="${esc(v ?? '')}" data-k="${fd.k}">`);
      case 'layout': {
        const now = sectionObj.columns.map(c => c.settings.span).join(',');
        return wrap(`<div class="dpb-layouts small">${LAYOUTS.map((l, i) => `<button type="button" class="dpb-layout-btn${l.join(',') === now ? ' is-current' : ''}" data-set-layout="${i}" title="${l.join(' + ')}">${l.map(n => `<span style="flex:${n}"></span>`).join('')}</button>`).join('')}</div>`, false);
      }
      case 'items': return wrap(`<div class="dpb-items">${(v || []).map((it, i) => `<div class="dpb-item"><div class="dpb-item-head"><strong>${i + 1}.</strong> <span>${esc(String(it.title || it.label || '').replace(/<[^>]+>/g, ''))}</span><span class="spacer"></span><button type="button" class="btn small ghost" data-item-move="${i}:-1"${i === 0 ? ' disabled' : ''}>↑</button><button type="button" class="btn small ghost" data-item-move="${i}:1"${i === v.length - 1 ? ' disabled' : ''}>↓</button><button type="button" class="btn small ghost danger" data-item-del="${i}">✕</button></div>${fd.sub.map(sf => sf.t === 'textarea'
        ? `<textarea rows="3" aria-label="${esc(sf.label)}" data-item="${i}" data-sub="${sf.k}" placeholder="${esc(sf.label)}">${esc(htmlToText(it[sf.k] || ''))}</textarea>`
        : sf.t === 'media'
          ? `<div class="dpb-item-media">${it[sf.k] && it[sf.k + 'Src'] ? `<img src="${esc(it[sf.k + 'Src'])}" alt="">` : ''}<button type="button" class="btn small" data-item-media="${i}:${sf.k}">${it[sf.k] ? 'Replace image' : 'Choose image'}</button></div>`
          : sf.t === 'number'
            ? `<input type="number" aria-label="${esc(sf.label)}" data-item="${i}" data-sub="${sf.k}" data-num value="${esc(it[sf.k] ?? '')}" placeholder="${esc(sf.label)}">`
            : `<input type="text" aria-label="${esc(sf.label)}" data-item="${i}" data-sub="${sf.k}" value="${esc(String(it[sf.k] || '').replace(/<[^>]+>/g, ''))}" placeholder="${esc(sf.label)}">`).join('')}</div>`).join('')}<button type="button" class="btn small" data-item-add>＋ Add</button></div>`, false);
    }
    return '';
  }
  const SWATCHES = ['#ffffff', '#f1f3f9', '#14213d', '#1d2026', '#3b5bdb', '#0f766e', '#e8590c', '#c2255c'];
  const swatches = k => `<div class="dpb-swatches">${SWATCHES.map(c => `<button type="button" style="background:${c}" data-swatch="${k}" data-value="${c}" title="${c}"></button>`).join('')}</div>`;

  function bindInspector(fields, s) {
    // Typing in the inspector redraws the canvas only; the inspector is drawn again when a field appears or goes.
    const redraw = debounce(() => { drawCanvas(); commitSoon(); }, 120);
    const visible = () => fields.map(x => x.showIf ? (x.showIf(s) ? 1 : 0) : '').join('');
    let shown = visible();
    const set = (k, v) => { s[k] = v; draw(); commit(); };
    const keepFocus = sel0 => {
      if (visible() === shown) return;
      shown = visible();
      drawInspector();
      const again = $(sel0, inspectorBox);
      if (again) { again.focus(); again.setSelectionRange?.(again.value.length, again.value.length); }
    };
    inspectorBox.oninput = e => {
      const t = e.target;
      if (t.dataset.k) {
        let v = t.dataset.bool !== undefined ? t.checked : t.value;
        if (t.dataset.num !== undefined) v = Number(v);
        if (t.dataset.lines !== undefined) v = t.value.split('\n').map(x => x.trim()).filter(Boolean).map(x => esc(x));
        if (t.type === 'range') t.nextElementSibling.textContent = t.value + (fields.find(x => x.k === t.dataset.k)?.unit || '');
        s[t.dataset.k] = v;
        const picker = $(`[data-color-for="${t.dataset.k}"]`, inspectorBox);
        if (picker && /^#[0-9a-f]{6}$/i.test(v)) picker.value = v;
        const clear = $(`[data-clear-k="${t.dataset.k}"]`, inspectorBox);
        if (clear) clear.hidden = !v;
        redraw();
        keepFocus(`[data-k="${t.dataset.k}"]`);
        return;
      }
      if (t.dataset.colorFor) { s[t.dataset.colorFor] = t.value; const txt = $(`[data-k="${t.dataset.colorFor}"]`, inspectorBox); if (txt) txt.value = t.value; redraw(); return; }
      if (t.dataset.item !== undefined) {
        const it = s.items[Number(t.dataset.item)];
        it[t.dataset.sub] = t.tagName === 'TEXTAREA' ? textToHtml(t.value) : t.dataset.num !== undefined ? Number(t.value) : t.dataset.sub === 'url' ? t.value.trim() : esc(t.value);
        const label = t.closest('.dpb-item').querySelector('.dpb-item-head span');
        if (t.dataset.sub === 'title' && label) label.textContent = t.value;
        redraw();
      }
    };
    inspectorBox.onchange = e => { if (e.target.dataset.k || e.target.dataset.colorFor || e.target.dataset.item !== undefined) { redraw.flush(); commit(); } };
    inspectorBox.onclick = async e => {
      const t = e.target.closest('button');
      if (!t) return;
      if (t.dataset.crumb) { const [kind, id] = t.dataset.crumb.split(':'); select(kind, id); return; }
      if (t.dataset.seg) { let v = t.dataset.value; if (t.dataset.num !== undefined) v = Number(v); set(t.dataset.seg, v, true); return; }
      if (t.dataset.swatch) { set(t.dataset.swatch, t.dataset.value, true); return; }
      if (t.dataset.clearK) { set(t.dataset.clearK, '', true); return; }
      if (t.dataset.inspMedia) {
        const m = await DP.pickImage();
        if (!m) return;
        s[t.dataset.inspMedia] = m.id;
        s[t.dataset.inspMedia + 'Src'] = t.dataset.inspMedia === 'bgImage' ? m.url : m.thumb;
        draw(); commit();
        if (!m.alt && t.dataset.inspMedia === 'mediaId') DP.toast('That image has no alternative text yet: add it here or in Media.', 'ok');
        return;
      }
      if (t.dataset.clearMedia) { s[t.dataset.clearMedia] = 0; s[t.dataset.clearMedia + 'Src'] = ''; draw(); commit(); return; }
      if (t.dataset.galleryAdd !== undefined) {
        const m = await DP.pickImage();
        if (!m) return;
        s.mediaIds = (s.mediaIds || []).concat(m.id);
        s.mediaIdsSrc = (s.mediaIdsSrc || []).concat(m.thumb);
        draw(); commit();
        return;
      }
      if (t.dataset.galleryRemove !== undefined) { const i = Number(t.dataset.galleryRemove); s.mediaIds.splice(i, 1); s.mediaIdsSrc.splice(i, 1); draw(); commit(); return; }
      if (t.dataset.setLayout) { setLayout(findSection(sel.id).section, LAYOUTS[Number(t.dataset.setLayout)]); draw(); commit(); return; }
      if (t.dataset.itemMedia) {
        const [i, k] = t.dataset.itemMedia.split(':');
        const m = await DP.pickImage();
        if (!m) return;
        s.items[Number(i)][k] = m.id;
        s.items[Number(i)][k + 'Src'] = m.url;
        draw(); commit();
        return;
      }
      if (t.dataset.itemAdd !== undefined) { const fd = fields.find(x => x.t === 'items'); s.items = (s.items || []).concat(fd.add()); draw(); commit(); return; }
      if (t.dataset.itemDel) { s.items.splice(Number(t.dataset.itemDel), 1); draw(); commit(); return; }
      if (t.dataset.itemMove) { const [i, d] = t.dataset.itemMove.split(':').map(Number); [s.items[i], s.items[i + d]] = [s.items[i + d], s.items[i]]; draw(); commit(); return; }
      if (t.dataset.colAct) {
        const found = findCol(sel.id);
        const cols = found.section.columns;
        const i = found.index;
        if (t.dataset.colAct === 'left') [cols[i - 1], cols[i]] = [cols[i], cols[i - 1]];
        else if (t.dataset.colAct === 'right') [cols[i + 1], cols[i]] = [cols[i], cols[i + 1]];
        else if (t.dataset.colAct === 'add') { const c = col(Math.max(1, Math.floor(12 / (cols.length + 1)))); cols.splice(i + 1, 0, c); sel = { kind: 'column', id: c.id }; }
        else if (t.dataset.colAct === 'del') {
          const gone = cols.splice(i, 1)[0];
          if (gone.elements.length && !confirm(`Delete this column and its ${gone.elements.length} element${gone.elements.length === 1 ? '' : 's'}?`)) { cols.splice(i, 0, gone); return; }
          sel = { kind: 'section', id: found.section.id };
        }
        draw(); commit();
      }
    };
  }

  // ------------------------------------------------------------------ builder or classic editor

  const pagesList = document.createElement('datalist');
  pagesList.id = 'dpb-pages';
  pagesList.innerHTML = (config.pages || []).map(p => `<option value="${esc(p.url)}">${esc(p.title)}</option>`).join('');
  document.body.append(pagesList);

  const modeButtons = $$('[data-editor-switch]', form);
  function setMode(mode) {
    modeInput.value = mode;
    form.dataset.mode = mode;
    const builder = mode === 'builder';
    root.hidden = !builder;
    rte.hidden = builder;
    if (inspectorBox) inspectorBox.closest('.panel').hidden = !builder;
    modeButtons.forEach(b => b.setAttribute('aria-pressed', String(b.dataset.editorSwitch === mode)));
  }
  modeButtons.forEach(b => b.addEventListener('click', async () => {
    const want = b.dataset.editorSwitch;
    if (want === modeInput.value) return;
    if (want === 'builder') {
      if (!doc) {
        const html = source.value.trim();
        doc = { version: 1, sections: html ? [section([12], {}, [col(12, [/\[[a-z]/i.test(html) || /<(table|iframe|div|figure|form)\b/i.test(html) ? el('html', { code: html }) : el('text', { html })])])] : [] };
        last = JSON.stringify(doc);
      }
      setMode('builder');
      draw();
      output.flush();
    } else {
      if (!confirm('Switch to the classic editor? The page keeps its content as HTML, but its layout can no longer be edited as sections and columns. (Undo by switching back before you save.)')) return;
      try {
        const r = await DP.api('blocks.render', { blocks: JSON.stringify(doc) });
        source.value = r.html;
        $('[data-rte-area]', form).innerHTML = r.html;
      } catch (err) { DP.toast(err.message, 'bad'); return; }
      setMode('classic');
      blocksInput.value = '';
      source.dispatchEvent(new Event('input', { bubbles: true }));
    }
  }));
  form.addEventListener('submit', () => {
    if (modeInput.value !== 'builder') { blocksInput.value = ''; return; }
    commitSoon.flush();
    output.flush();
    blocksInput.value = JSON.stringify(doc);
  }, true);

  // A new post opens in the builder with an empty page.
  if (!doc && modeInput.value === 'builder') doc = { version: 1, sections: [] };
  if (doc) {
    sanitizeDoc(doc);
    last = JSON.stringify(doc);
    setMode('builder');
    draw();
    output.flush();
  } else {
    setMode('classic');
  }
  loadSaved();
})();
