/**
 * Listings that read the site's content, as shortcodes (and page builder elements that write them):
 *
 *   [portfolio type="standard" columns="4" category="kitchen" filter="yes" count="24" show="8" more="yes"]
 *       type: standard (title under the image), gallery (title over it), masonry, pinterest (masonry, title over),
 *       list (image beside the text), featured (the first one large), carousel (a row that slides)
 *       ratio: square, landscape, portrait, original · gap: none, small, normal, large · order: date, menu, title, random
 *       hover: zoom, overlay, outline · details: category, excerpt, none
 *   [testimonials layout="slider" category="kitchen" count="10" columns="1" service="16"]   layout: slider, grid, list; service: a page id
 *   [blog layout="boxes" columns="3" count="6" category="news" excerpt="yes" image="yes"]   layout: boxes, masonry, list, minimal
 *
 * The markup uses dp- classes styled by core/assets/blocks.css (themes restyle them); core/assets/blocks.js adds the
 * filters, "Load more" and sliding. Everything is in the page without JavaScript (all items show, sliders scroll).
 */
component {

    public any function init(required any app) {
        variables.app = arguments.app;
        variables.util = arguments.app.util;
        return this;
    }

    public void function registerShortcodes() {
        var h = variables.app.hooks;
        h.addShortcode("portfolio", this, "scPortfolio");
        h.addShortcode("testimonials", this, "scTestimonials");
        h.addShortcode("blog", this, "scBlog");
    }

    // ---------------------------------------------------------------- portfolio

    public string function scPortfolio(struct attrs = {}) { return portfolioBox(arguments.attrs).html; }

    /**
     * The portfolio on pages of their own (/gallery/, /gallery/page/2/, ...): attrs as scPortfolio's, with page (the
     * page shown), base (the address of page 1) and allUrl (where "All" goes). show is the number on a page. "Load more"
     * is a link to the next page, which the script brings in without leaving; filters are links to the categories.
     * Returns html and pages (how many there are); past the last page html is empty.
     */
    public struct function portfolioPaged(struct attrs = {}) { return portfolioBox(arguments.attrs); }

    private struct function portfolioBox(struct attrs = {}) {
        var a = attrsWith(arguments.attrs, { type: "standard", columns: 3, category: "", tag: "", filter: "no", count: 12, show: 0, more: "no",
            ratio: "square", gap: "normal", order: "menu", hover: "zoom", details: "category", title: "", page: 0, base: "", allUrl: "" });
        var none = { html: "", pages: 1 };
        var type = pick(a.type, "standard,gallery,masonry,pinterest,list,featured,carousel", "standard");
        var cols = min(6, max(1, val(a.columns)));
        var tax = "portfolio-category";
        // The chosen categories (and what is under them); none: every project.
        var chosen = [];
        for (var slug in variables.util.splitList(a.category)) {
            var t = variables.app.content.getTerm(tax, slug);
            if (!isNull(local.t)) arrayAppend(chosen, t);
        }
        var termIds = [];
        for (var c in chosen) for (var tid in variables.app.content.withChildren(c.id)) arrayAppend(termIds, tid);
        if (arrayLen(chosen) && !arrayLen(termIds)) return none;
        // Portfolio tags (slugs): only projects with one of them (and in the chosen categories, when there are some).
        var tagIds = [];
        for (var tagSlug in variables.util.splitList(a.tag)) {
            var tg = variables.app.content.getTerm("portfolio-tag", tagSlug);
            if (!isNull(local.tg)) arrayAppend(tagIds, tg.id);
        }
        if (len(trim(a.tag)) && !arrayLen(tagIds)) return none;
        var listOpts = { type: "portfolio", termIds: arrayLen(tagIds) ? tagIds : termIds, perPage: min(500, max(1, val(a.count))), order: orderBy(a.order) };
        var items = variables.app.content.listPosts(listOpts).items;
        if (arrayLen(tagIds) && arrayLen(termIds)) {
            listOpts.termIds = termIds;
            listOpts.perPage = 500;
            var inCats = arrayMap(variables.app.content.listPosts(listOpts).items, function(x) { return x.id; });
            items = arrayFilter(items, function(x) { return arrayFind(inCats, x.id) > 0; });
        }
        if (!arrayLen(items)) return none;
        var termsByPost = termsFor(items, tax);
        var parents = parentMap(tax);

        // Filter buttons: the categories under the chosen ones, or the top ones when none was chosen.
        var filterTerms = [];
        if ((a.filter == "yes" || a.filter == true) && type != "carousel") {
            var tree = variables.app.content.termTree(tax);
            for (var tt in tree) {
                var under = arrayLen(chosen) ? arrayFind(arrayMap(chosen, function(x) { return x.id; }), val(tt.parent_id)) > 0 : val(tt.parent_id) == 0;
                if (under) arrayAppend(filterTerms, tt);
            }
            // Only filters that have something to show.
            filterTerms = arrayFilter(filterTerms, function(ft) {
                for (var pid in termsByPost) for (var pt in termsByPost[pid]) if (isUnder(pt.id, ft.id, parents)) return true;
                return false;
            });
        }

        // On pages of their own: this page's projects; filters (more than one page) are links to the categories.
        var paged = val(a.page) > 0 && val(a.show) > 0 && type != "carousel";
        var pages = 1;
        var pageNo = 1;
        var linkFilters = false;
        if (paged) {
            var per = int(val(a.show));
            pages = max(1, ceiling(arrayLen(items) / per));
            pageNo = int(val(a.page));
            if (pageNo > pages) return { html: "", pages: pages };
            items = arraySlice(items, (pageNo - 1) * per + 1, min(per, arrayLen(items) - (pageNo - 1) * per));
            if (pages > 1) {
                linkFilters = true;
                // A tag's projects across categories: a category link would leave the tag, so no filters.
                if (len(trim(a.tag))) filterTerms = [];
            }
        }

        var ratio = pick(a.ratio, "square,landscape,portrait,original", "square");
        if (listFind("masonry,pinterest", type)) ratio = "original";
        var classes = "dp-portfolio dp-pf-#type# dp-pf-ratio-#ratio# dp-pf-gap-#pick(a.gap, 'none,small,normal,large', 'normal')# dp-pf-hover-#pick(a.hover, 'zoom,overlay,outline', 'zoom')#";
        var shown = val(a.show);
        var attrsHtml = ' class="#classes#" style="--dp-cols:#cols#" data-dp-portfolio';
        if (!linkFilters && !paged && (a.more == "yes" || a.more == true) && shown > 0 && shown < arrayLen(items)) attrsHtml &= ' data-show="#shown#"';
        if (paged && pages > 1) attrsHtml &= ' data-dp-paged';
        var html = '<div' & attrsHtml & '>';
        if (len(trim(a.title))) html &= '<h2 class="dp-pf-heading">#e(a.title)#</h2>';
        if (arrayLen(filterTerms) && linkFilters) {
            html &= '<nav class="dp-pf-filter" aria-label="Show projects in"><a href="#attr(len(a.allUrl) ? a.allUrl : a.base)#" aria-current="true">All</a>';
            for (var lf in filterTerms) html &= '<a href="#attr(variables.app.router.termUrl(lf))#">#e(lf.name)#</a>';
            html &= '</nav>';
        } else if (arrayLen(filterTerms)) {
            html &= '<div class="dp-pf-filter" role="group" aria-label="Show projects in"><button type="button" aria-pressed="true" data-filter="*">All</button>';
            for (var f in filterTerms) html &= '<button type="button" aria-pressed="false" data-filter="#attr(f.slug)#">#e(f.name)#</button>';
            html &= '</div>';
        }
        var sizes = type == "list" ? "(min-width: 60rem) 40vw, 100vw" : "(min-width: 75rem) #int(100 / cols)#vw, (min-width: 40rem) 50vw, 100vw";
        html &= type == "carousel" ? '<div class="dp-slider" data-dp-slider data-per-view="#cols#"><div class="dp-slides">' : '<div class="dp-pf-grid">';
        var i = 0;
        for (var p in items) {
            i++;
            var cats = termsByPost[p.id] ?: [];
            var slugs = [];
            for (var ct in cats) for (var anc in ancestors(ct.id, parents)) if (!arrayFind(slugs, anc.slug)) arrayAppend(slugs, anc.slug);
            var href = attr(variables.app.router.postUrl(p));
            var img = "";
            var m = variables.app.media.get(val(p.featured_media_id));
            if (!isNull(local.m)) img = variables.app.media.picture(m, { sizes: (type == "featured" && i == 1) ? "(min-width: 60rem) 66vw, 100vw" : sizes, alt: len(m.alt) ? m.alt : p.title });
            var catText = arrayToList(arrayMap(cats, function(x) { return x.name; }), ", ");
            var info = "";
            if (a.details == "category" && len(catText)) info = '<p class="dp-pf-cats">#e(catText)#</p>';
            if (a.details == "excerpt" || type == "list") info &= '<p class="dp-pf-excerpt">#e(variables.app.content.excerptOf(p, 26))#</p>';
            var subtitle = variables.app.content.meta(p).subtitle ?: "";
            if (len(subtitle) && a.details != "none") info = '<p class="dp-pf-cats">#e(subtitle)#</p>' & info;
            html &= '<article class="dp-pf-item' & (type == "carousel" ? ' dp-slide' : '') & '" data-cats="#attr(arrayToList(slugs, " "))#">'
                & '<a class="dp-pf-media" href="#href#" tabindex="-1" aria-hidden="true">#len(img) ? img : '<span class="dp-pf-blank"></span>'#<span class="dp-pf-view">View project</span></a>'
                & '<div class="dp-pf-text"><h3 class="dp-pf-title"><a href="#href#">#e(p.title)#</a></h3>#info#'
                & (type == "list" ? '<a class="dp-pf-link" href="#href#">View project</a>' : '') & '</div></article>';
        }
        html &= type == "carousel" ? '</div></div>' : '</div>';
        if (find("data-show=", attrsHtml)) html &= '<div class="dp-pf-more"><button type="button" class="dp-button dp-button-outline" data-dp-more>Load more</button></div>';
        if (paged && pages > 1) {
            var r = variables.app.router;
            if (pageNo < pages) html &= '<div class="dp-pf-more"><a class="dp-button dp-button-outline" rel="next" href="#attr(r.paged(a.base, pageNo + 1))#" data-dp-next>Load more</a></div>';
            // Every page by number, for those without the script (and for search engines).
            html &= '<nav class="pagination dp-pf-pages" aria-label="Pages"><ul>';
            for (var n = 1; n <= pages; n++) {
                if (pages > 9 && n > 2 && n < pages - 1 && abs(n - pageNo) > 2) {
                    if (n == 3 || n == pages - 2) html &= '<li class="gap" aria-hidden="true">…</li>';
                    continue;
                }
                html &= n == pageNo ? '<li><span aria-current="page">#n#</span></li>' : '<li><a href="#attr(r.paged(a.base, n))#">#n#</a></li>';
            }
            html &= '</ul></nav>';
        }
        return { html: html & '</div>', pages: pages };
    }

    // ---------------------------------------------------------------- testimonials

    public string function scTestimonials(struct attrs = {}) {
        var a = attrsWith(arguments.attrs, { layout: "slider", category: "", count: 10, columns: 1, order: "menu", autoplay: 7, title: "", service: "" });
        var layout = pick(a.layout, "slider,grid,list", "slider");
        var count = min(100, max(1, val(a.count)));
        var service = int(val(a.service));
        // With service (a page id), only the testimonials about that service: every one is read, then the first count kept.
        var opts = { type: "testimonial", perPage: service > 0 ? 500 : count, order: orderBy(a.order) };
        if (len(a.category)) {
            var t = variables.app.content.getTerm("testimonial-category", a.category);
            if (isNull(local.t)) return "";
            opts.termId = t.id;
        }
        var items = variables.app.content.listPosts(opts).items;
        if (service > 0) {
            items = arrayFilter(items, function(p) { return arrayFind(variables.app.content.serviceIds(p), service) > 0; });
            if (arrayLen(items) > count) items = arraySlice(items, 1, count);
        }
        if (!arrayLen(items)) return "";
        var cols = min(4, max(1, val(a.columns)));
        var html = '<div class="dp-testimonials dp-t-#layout#" style="--dp-cols:#cols#">';
        if (len(trim(a.title))) html &= '<h2 class="dp-t-heading">#e(a.title)#</h2>';
        html &= layout == "slider" ? '<div class="dp-slider" data-dp-slider data-per-view="#cols#" data-autoplay="#val(a.autoplay) * 1000#"><div class="dp-slides">' : '<div class="dp-t-grid">';
        for (var p in items) {
            var meta = variables.app.content.meta(p);
            var photo = "";
            var m = variables.app.media.get(val(p.featured_media_id));
            if (!isNull(local.m)) photo = variables.app.media.picture(m, { sizes: "4rem", class: "dp-t-photo", alt: "" });
            var stars = val(meta.rating ?: 0);
            var who = '<strong class="dp-t-name">#e(p.title)#</strong>';
            var role = trim((meta.role ?: "") & (len(meta.role ?: "") && len(meta.company ?: "") ? ", " : "") & (meta.company ?: ""));
            if (len(role)) who &= '<span class="dp-t-role">#e(role)#</span>';
            html &= '<figure class="dp-testimonial' & (layout == "slider" ? ' dp-slide' : '') & '">'
                & (stars ? '<p class="dp-t-stars" aria-label="#stars# out of 5">#repeatString("★", stars)##repeatString("☆", 5 - stars)#</p>' : '')
                & '<blockquote class="dp-t-quote">#variables.app.blocks.rich(p.content)#</blockquote>'
                & '<figcaption>#photo#<span class="dp-t-who">#who#</span></figcaption></figure>';
        }
        html &= layout == "slider" ? '</div></div>' : '</div>';
        return html & '</div>';
    }

    // ---------------------------------------------------------------- blog

    public string function scBlog(struct attrs = {}) {
        var a = attrsWith(arguments.attrs, { layout: "boxes", columns: 3, count: 6, category: "", excerpt: "yes", image: "yes", date: "yes", more: "Read more" });
        var layout = pick(a.layout, "boxes,masonry,list,minimal", "boxes");
        var opts = { type: "post", perPage: min(30, max(1, val(a.count))) };
        if (len(a.category)) {
            var t = variables.app.content.getTerm("category", a.category);
            if (isNull(local.t)) return "";
            opts.termId = t.id;
        }
        var items = variables.app.content.listPosts(opts).items;
        if (!arrayLen(items)) return "";
        var cols = min(4, max(1, val(a.columns)));
        variables.app.content.preloadTerms(arrayMap(items, function(x) { return x.id; }), "category");
        var html = '<div class="dp-blog dp-blog-#layout#" style="--dp-cols:#cols#">';
        for (var p in items) {
            var href = attr(variables.app.router.postUrl(p));
            var img = "";
            if (a.image == "yes" && layout != "minimal") {
                var m = variables.app.media.get(val(p.featured_media_id));
                if (!isNull(local.m)) img = '<a class="dp-blog-media" href="#href#" tabindex="-1" aria-hidden="true">' & variables.app.media.picture(m, { sizes: layout == "list" ? "(min-width: 60rem) 30vw, 100vw" : "(min-width: 60rem) #int(100 / cols)#vw, 100vw", alt: "" }) & '</a>';
            }
            var d = variables.util.parseDbDate(p.published_at);
            var date = a.date == "yes" && isDate(d) ? '<time datetime="#attr(variables.util.isoDate(p.published_at))#">#e(dateFormat(d, variables.app.options.get("site.dateFormat", "mmmm d, yyyy")))#</time>' : "";
            var cats = variables.app.content.termsOf(p.id, "category");
            html &= '<article class="dp-blog-item">#img#<div class="dp-blog-text">'
                & (len(date) || arrayLen(cats) ? '<p class="dp-blog-meta">#date##len(date) && arrayLen(cats) ? ' · ' : ''##arrayLen(cats) ? e(cats[1].name) : ''#</p>' : '')
                & '<h3 class="dp-blog-title"><a href="#href#">#e(p.title)#</a></h3>'
                & (a.excerpt == "yes" && layout != "minimal" ? '<p class="dp-blog-excerpt">#e(variables.app.content.excerptOf(p, 24))#</p>' : '')
                & (len(trim(a.more)) && layout != "minimal" ? '<a class="dp-blog-more" href="#href#">#e(a.more)#<span class="visually-hidden">: #e(p.title)#</span></a>' : '')
                & '</div></article>';
        }
        return html & '</div>';
    }

    // ---------------------------------------------------------------- helpers

    private struct function attrsWith(required struct given, required struct defaults) {
        var a = duplicate(arguments.defaults);
        for (var k in arguments.given) a[lCase(k)] = arguments.given[k];
        return a;
    }

    private string function pick(any value, required string allowed, required string fallback) {
        var v = lCase(trim(toString(arguments.value)));
        return listFind(arguments.allowed, v) ? v : arguments.fallback;
    }

    private string function orderBy(any order) {
        switch (lCase(arguments.order)) {
            case "date": return "p.published_at DESC, p.id DESC";
            case "title": return "p.title";
            case "random": return variables.app.db.getDialect() == "mysql" ? "RAND()" : "RANDOM()";
        }
        return "p.menu_order, p.published_at DESC, p.id DESC";
    }

    /** The terms of a taxonomy each item has, by item id (one query for the whole listing). */
    private struct function termsFor(required array items, required string taxonomy) {
        var out = {};
        if (!arrayLen(arguments.items)) return out;
        var ids = arrayMap(arguments.items, function(p) { return p.id; });
        for (var r in variables.app.db.rows("SELECT pt.post_id, t.id, t.name, t.slug, t.parent_id FROM {post_terms} pt JOIN {terms} t ON t.id = pt.term_id WHERE t.taxonomy = :tax AND pt.post_id IN (:ids) ORDER BY t.name",
            { tax: arguments.taxonomy, ids: { value: arrayToList(ids), list: true, cfsqltype: "integer" } })) {
            if (!structKeyExists(out, r.post_id)) out[r.post_id] = [];
            arrayAppend(out[r.post_id], r);
        }
        return out;
    }

    private struct function parentMap(required string taxonomy) {
        var out = {};
        for (var t in variables.app.content.listTerms(arguments.taxonomy)) out[t.id] = t;
        return out;
    }

    /** The term and its parents (so a project in "Painted" also shows under "Kitchen"). */
    private array function ancestors(required numeric termId, required struct terms) {
        var out = [];
        var id = arguments.termId;
        for (var g = 0; g < 8 && structKeyExists(arguments.terms, id); g++) {
            arrayAppend(out, arguments.terms[id]);
            id = val(arguments.terms[id].parent_id);
        }
        return out;
    }

    private boolean function isUnder(required numeric termId, required numeric ancestorId, required struct terms) {
        for (var a in ancestors(arguments.termId, arguments.terms)) if (a.id == arguments.ancestorId) return true;
        return false;
    }

    private string function e(any text = "") { return variables.util.e(arguments.text); }
    private string function attr(any text = "") { return variables.util.attr(arguments.text); }

}
