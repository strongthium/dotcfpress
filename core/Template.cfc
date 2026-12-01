/**
 * The template API: inside every theme template, partial and layout this component is `dp`. One is made for each
 * page rendered. Methods taking a post default to the current one (the single post or page, or the post a loop is
 * on when passed). Everything returned as HTML is already escaped; text from dp.title() etc. is escaped too.
 */
component {

    public any function init(required any app, required struct ctx, required string theme) {
        variables.app = arguments.app;
        variables.ctx = arguments.ctx;
        variables.theme = arguments.theme;
        variables.dp = this;
        variables.useLayout = true;
        variables.bodyHtml = "";
        return this;
    }

    // ---------------------------------------------------------------- rendering

    public string function renderPage(required string file) {
        savecontent variable="local.body" {
            include "/themes/#variables.theme#/#arguments.file#";
        }
        variables.bodyHtml = local.body;
        if (variables.useLayout && fileExists(variables.app.path("themes/#variables.theme#/layout.cfm"))) {
            savecontent variable="local.page" {
                include "/themes/#variables.theme#/layout.cfm";
            }
            return local.page;
        }
        return local.body;
    }

    /** Page n of what is shown: its own address for 1, then <address>/page/n/ (a page, a category, a type's listing). */
    public string function pageUrl(required numeric n) { return variables.app.router.paged(pageBase(), arguments.n); }

    /** The address of page 1 of what is shown. */
    public string function pageBase() {
        if (type() == "page") return variables.app.router.postUrl(variables.ctx.post);
        return variables.ctx.pagination.base ?: "/";
    }

    /** The listing page asked for (/blog/page/3/ is 3). */
    public numeric function pageNumber() { return max(1, int(variables.ctx.route.page ?: 1)); }

    /**
     * A template that lists things over pages of its own size (/blog/page/2/, /gallery/page/2/) says so, with how
     * many pages there are. Each page then has "Page n" in its title, its own canonical and prev/next links. Past the
     * last page is not found; so is /<page>/page/n/ for a page whose template doesn't call this.
     */
    public void function paging(required numeric pages) {
        var base = pageBase();
        structAppend(variables.ctx.pagination, { page: pageNumber(), pages: max(1, int(arguments.pages)), base: base, paged: true }, true);
    }

    /** The template's output, for layout.cfm. */
    public string function body() { return variables.bodyHtml; }

    /** The template writes the whole page itself (no layout.cfm). */
    public void function noLayout() { variables.useLayout = false; }

    /** partials/<name>.cfm of the theme; it reads args. */
    public string function partial(required string name, struct args = {}) {
        var file = "/themes/#variables.theme#/partials/#reReplace(arguments.name, '[^a-z0-9_-]', '', 'all')#.cfm";
        if (!fileExists(variables.app.path(file))) return "";
        savecontent variable="local.out" {
            include file;
        }
        return local.out;
    }

    // ---------------------------------------------------------------- the request

    public struct function ctx() { return variables.ctx; }
    public any function app() { return variables.app; }
    public string function type() { return variables.ctx.route.type; }
    public boolean function isHome() { return listFind("home,posts", type()) > 0 || isFront(); }
    public boolean function isFront() { return type() == "page" && (variables.ctx.route.isFront ?: false); }
    public boolean function isSingle() { return type() == "single"; }
    public boolean function isPage() { return type() == "page"; }
    public boolean function isArchive() { return listFind("category,tag,author,taxonomy,typeArchive", type()) > 0; }
    /** The content type being shown (a single item's, a type listing's), or "". */
    public string function postType(any p) {
        if (structKeyExists(arguments, "p") && isStruct(arguments.p)) return arguments.p.type;
        if (type() == "typeArchive") return variables.ctx.route.postType;
        return isStruct(variables.ctx.post ?: "") ? variables.ctx.post.type : "";
    }
    public boolean function isSearch() { return type() == "search"; }
    public boolean function is404() { return type() == "notfound"; }
    public boolean function isError() { return type() == "error"; }
    public numeric function statusCode() { return isError() ? variables.ctx.route.status : (is404() ? 404 : 200); }

    public array function posts() { return variables.ctx.posts; }
    public boolean function hasPosts() { return arrayLen(variables.ctx.posts) > 0; }
    public any function post() { return variables.ctx.post ?: javacast("null", ""); }
    public string function searchQuery() { return e(variables.ctx.query ?: ""); }

    // ---------------------------------------------------------------- the site

    public string function site(string key = "title") {
        switch (arguments.key) {
            case "url": return variables.app.siteUrl();
            case "language": return e(variables.app.options.get("site.language", "en"));
            default: return e(variables.app.options.get("site." & arguments.key, ""));
        }
    }

    public string function lang() { return attr(variables.app.options.get("site.language", "en")); }

    /** A link to a site path, in the form the site supports (pretty or /index.cfm/…). */
    public string function link(string path = "/") { return attr(variables.app.router.link(arguments.path)); }

    /** A file of the theme, with a version so browsers refetch it when it changes. */
    public string function asset(required string path) {
        var rel = "themes/#variables.theme#/" & reReplace(arguments.path, "^/+", "");
        var v = "";
        try { v = "?v=" & left(hash(getFileInfo(variables.app.path(rel)).lastModified), 8); } catch (any ignored) {}
        return attr("/" & rel & v);
    }

    public any function option(required string path, any fallback = "") { return variables.app.options.get(arguments.path, arguments.fallback); }

    public any function setting(required string id) { return variables.app.themes.setting(arguments.id, variables.theme); }

    /** The site logo (Settings, General) as an image, else the title. */
    public string function logo(string class = "") {
        var m = variables.app.media.get(val(variables.app.options.get("site.logoMediaId", 0)));
        if (isNull(local.m)) return '<span class="#attr(arguments.class)#">#site()#</span>';
        return variables.app.media.picture(m, { alt: variables.app.options.get("site.title"), class: arguments.class, sizes: "240px", eager: true });
    }

    /** Everything that belongs in <head>: SEO and social tags, then what the theme and plugins add (the head action). */
    public string function head() {
        // The styles and script of page builder layouts and of listings (portfolio, testimonials, sliders), on every page:
        // themes, menus and footers use them too.
        var blocks = chr(10) & '<link rel="stylesheet" href="#variables.app.asset("core/assets/blocks.css")#">'
            & chr(10) & '<script src="#variables.app.asset("core/assets/blocks.js")#" defer></script>';
        // Settings, Code: the site's own tags (analytics, verification, chat), as the administrator wrote them.
        var own = variables.app.options.get("code.head", "");
        // The Google tag (Settings, Code) comes first, as Google asks: at the top of <head>.
        var gtag = variables.app.seo.googleTagSnippet();
        return (len(gtag) ? gtag & chr(10) : "") & variables.app.seo.headTags(variables.ctx) & blocks & chr(10) & editMeta() & chr(10) & variables.app.hooks.capture("head", { ctx: variables.ctx, dp: this }) & (len(own) ? chr(10) & own : "");
    }

    /**
     * Where this page is edited in the administration, for the edit button blocks.js shows to whoever is signed in there
     * on this browser: <meta name="dp-edit" content="edit address, or empty" data-admin="/dp-admin/" data-label="Edit page">.
     * Every visitor gets the same tag, so pages stay cacheable; the button appears only where the administration left its mark.
     */
    private string function editMeta() {
        var app = variables.app;
        var r = variables.ctx.route ?: {};
        var rt = r.type ?: "";
        var admin = reReplace(app.siteUrl(), "^https?://[^/]+", "") & "/dp-admin/";
        var href = "";
        var label = "";
        if (isStruct(variables.ctx.post ?: "")) {
            var p = variables.ctx.post;
            href = "edit.cfm?id=" & p.id;
            label = "Edit " & lCase(app.types.get(p.type).singular ?: "page");
        } else if (listFind("category,tag,taxonomy", rt) && isStruct(r.term ?: "")) {
            var tax = rt == "taxonomy" ? r.taxonomy : rt;
            href = "terms.cfm?tax=" & encodeForURL(tax) & "&edit=" & r.term.id;
            label = "Edit " & lCase(app.types.taxonomy(tax).singular ?: "term");
        } else if (rt == "author" && isStruct(r.author ?: "")) {
            href = "user-edit.cfm?id=" & r.author.id;
            label = "Edit author";
        } else if (rt == "typeArchive" && len(r.postType ?: "")) {
            href = "posts.cfm?type=" & encodeForURL(r.postType);
            label = app.types.get(r.postType).label ?: "Edit";
        }
        return '<meta name="dp-edit" content="#attr(len(href) ? admin & href : "")#" data-admin="#attr(admin)#" data-label="#attr(label)#">';
    }

    /** What plugins and the theme add before </body> (the footer action). */
    public string function footer() {
        var own = variables.app.options.get("code.footer", "");
        var noscript = variables.app.seo.googleTagNoscript();
        return (len(noscript) ? noscript & chr(10) : "") & variables.app.hooks.capture("footer", { ctx: variables.ctx, dp: this }) & (len(own) ? chr(10) & own : "");
    }

    public string function bodyClass(string extra = "") {
        var list = ["type-" & type()];
        if (isFront()) arrayAppend(list, "front-page");
        if (structKeyExists(variables.ctx, "post") && isStruct(variables.ctx.post)) arrayAppend(list, "post-" & variables.ctx.post.id);
        if (len(arguments.extra)) arrayAppend(list, arguments.extra);
        list = variables.app.hooks.applyFilters("body_class", list, { ctx: variables.ctx });
        return attr(arrayToList(list, " "));
    }

    /** Output of an action at this point of the template. */
    public string function hook(required string name, struct args = {}) {
        arguments.args.dp = this;
        return variables.app.hooks.capture(arguments.name, arguments.args);
    }

    public any function filter(required string name, any value, struct args = {}) {
        return variables.app.hooks.applyFilters(arguments.name, arguments.value, arguments.args);
    }

    // ---------------------------------------------------------------- a post

    public string function title(any p) {
        var x = postOf(arguments);
        return e(variables.app.hooks.applyFilters("the_title", x.title, { post: x }));
    }

    public string function permalink(any p) { return attr(variables.app.router.postUrl(postOf(arguments))); }

    public string function content(any p) { return variables.app.content.render(postOf(arguments)); }

    public string function excerpt(any p, numeric words = 40) { return e(variables.app.content.excerptOf(postOf(arguments), arguments.words)); }

    public string function date(any p, string mask = "") {
        var x = postOf(arguments);
        var d = variables.app.util.parseDbDate(len(x.published_at) ? x.published_at : x.created_at);
        if (!isDate(d)) return "";
        return e(dateFormat(d, len(arguments.mask) ? arguments.mask : variables.app.options.get("site.dateFormat", "mmmm d, yyyy")));
    }

    public string function isoDate(any p) {
        var x = postOf(arguments);
        return attr(variables.app.util.isoDate(len(x.published_at) ? x.published_at : x.created_at));
    }

    public string function modifiedIso(any p) { return attr(variables.app.util.isoDate(postOf(arguments).updated_at)); }

    /** {name, url} of the author ({} when unknown); name and url are escaped. */
    public struct function author(any p) {
        var u = variables.app.users.get(val(postOf(arguments).author_id));
        if (isNull(local.u)) return {};
        return { name: e(u.name), url: attr(variables.app.router.authorUrl(u)), bio: e(u.bio) };
    }

    /** [{name, url}] (escaped). */
    public array function categories(any p) { return termLinks(postOf(arguments), "category"); }
    public array function tags(any p) { return termLinks(postOf(arguments), "tag"); }
    /** Terms of any taxonomy: [{name, url, slug}] (escaped). */
    public array function terms(required string taxonomy, any p) { return termLinks(postOf(arguments), arguments.taxonomy); }

    // ---------------------------------------------------------------- fields of content types

    /** A field of the item (a project's layout, a post's format…), or fallback. Not escaped. */
    public any function meta(required string key, any p, any fallback = "") {
        var m = variables.app.content.meta(postOf(arguments));
        return structKeyExists(m, arguments.key) && !isNull(m[arguments.key]) ? m[arguments.key] : arguments.fallback;
    }

    /** standard, quote, link, video, gallery, audio, aside. */
    public string function format(any p) {
        var f = meta("format", postOf(arguments), "standard");
        return listFind("standard,quote,link,video,gallery,audio,aside", f) ? f : "standard";
    }

    /** The item's gallery as media records (a project's images, a gallery post's). */
    public array function gallery(any p) {
        var out = [];
        var ids = meta("gallery", postOf(arguments), []);
        if (isArray(ids)) variables.app.media.preload(ids);
        for (var id in ids) {
            var m = variables.app.media.get(val(id));
            if (!isNull(local.m)) arrayAppend(out, m);
        }
        return out;
    }

    /** A project's details: [{label, value}] (escaped; links in values stay links). */
    public array function fields(any p) {
        var out = [];
        for (var f in meta("fields", postOf(arguments), [])) {
            if (!isStruct(f) || !len(trim(f.label ?: "") & trim(f.value ?: ""))) continue;
            var v = trim(f.value ?: "");
            var link = trim(f.url ?: "");
            var html = reFindNoCase("^https?://\S+$", v) ? '<a href="' & attr(v) & '" rel="noopener" target="_blank">' & e(reReplace(v, "^https?://(www\.)?", "")) & '</a>' : replace(e(v), chr(10), "<br>", "all");
            // A detail with a link of its own (a supplier's site, the page of a material).
            if (len(link) && !reFindNoCase("^\s*(javascript|data):", link) && !reFindNoCase("^https?://\S+$", v))
                html = '<a href="' & attr(link) & '"' & (reFindNoCase("^https?://", link) ? ' rel="noopener" target="_blank"' : '') & '>' & html & '</a>';
            arrayAppend(out, { label: e(f.label ?: ""), value: html });
        }
        return out;
    }

    /** A media item (or its id) as a responsive <picture>; "" when there is none. opts as for the featured image. */
    public string function image(required any media, struct opts = {}) {
        var m = isStruct(arguments.media) ? arguments.media : variables.app.media.get(val(arguments.media));
        return isNull(local.m) ? "" : variables.app.media.picture(m, arguments.opts);
    }

    /** A media item's file address (the largest WebP), for backgrounds and links. */
    public string function imageUrl(required any media, numeric minWidth = 0) {
        var m = isStruct(arguments.media) ? arguments.media : variables.app.media.get(val(arguments.media));
        return isNull(local.m) ? "" : attr(variables.app.media.fileUrl(m, arguments.minWidth));
    }

    /** Published items for a template: { type, count, termId, order, exclude }. */
    public array function query(struct opts = {}) {
        var o = { type: "post", perPage: val(arguments.opts.count ?: 10) };
        structAppend(o, arguments.opts, true);
        var items = variables.app.content.listPosts(o).items;
        var skip = val(arguments.opts.exclude ?: 0);
        if (skip) items = arrayFilter(items, function(x) { return x.id != skip; });
        return items;
    }

    /** Terms of a taxonomy in tree order with depth, each {id, name, slug, url, depth, parent_id}. */
    public array function termTree(required string taxonomy) {
        return arrayMap(variables.app.content.termTree(arguments.taxonomy), function(t) {
            return { id: t.id, name: e(t.name), slug: t.slug, url: attr(variables.app.router.termUrl(t)), depth: t.depth, parent_id: val(t.parent_id) };
        });
    }

    public any function term() { return variables.ctx.term ?: javacast("null", ""); }

    /** Whether the post has text or media to show: not only empty paragraphs, line breaks or comments left by a paste. */
    public boolean function hasContent(any p) {
        var html = toString(postOf(arguments).content ?: "");
        if (reFindNoCase("<(img|picture|video|iframe|svg|form|object|embed|audio)\b", html)) return true;
        return len(trim(replace(variables.app.util.stripHtml(reReplace(html, "<!--.*?-->", "", "all")), chr(160), "", "all"))) > 0;
    }

    public boolean function hasFeaturedImage(any p) { return val(postOf(arguments).featured_media_id) > 0 && !isNull(variables.app.media.get(val(postOf(arguments).featured_media_id))); }

    /** <picture> of the featured image. opts: sizes, class, eager (true for the main image at the top of a page). */
    public string function featuredImage(any p, struct opts = {}) {
        var m = variables.app.media.get(val(postOf(arguments).featured_media_id));
        return isNull(local.m) ? "" : variables.app.media.picture(m, arguments.opts);
    }

    public numeric function readingTime(any p) { return val(postOf(arguments).reading_minutes); }
    public string function readingLevel(any p) { return e(postOf(arguments).reading_level); }
    public numeric function wordCount(any p) { return val(postOf(arguments).word_count); }

    /** {prev, next}: the older and newer post, each {title, url} (escaped) or {}. */
    public struct function adjacent(any p) {
        var x = postOf(arguments);
        var older = variables.app.content.adjacent(x, false);
        var newer = variables.app.content.adjacent(x, true);
        return {
            prev: isNull(local.older) ? {} : { title: e(older.title), url: attr(variables.app.router.postUrl(older)) },
            next: isNull(local.newer) ? {} : { title: e(newer.title), url: attr(variables.app.router.postUrl(newer)) }
        };
    }

    public array function related(any p, numeric count = 3) { return variables.app.content.related(postOf(arguments), arguments.count); }

    // ---------------------------------------------------------------- listings

    public string function archiveTitle() {
        switch (type()) {
            case "category": return e(variables.ctx.term.name);
            case "tag": return e("##" & variables.ctx.term.name);
            case "author": return e(variables.ctx.author.name);
            case "taxonomy": return e(variables.ctx.term.name);
            case "typeArchive": return e(variables.app.types.get(variables.ctx.route.postType).label);
            case "search": return "Search results for “" & e(variables.ctx.query) & "”";
            default: return "";
        }
    }

    public string function archiveDescription() {
        if (listFind("category,tag,taxonomy", type())) return e(variables.ctx.term.description);
        if (type() == "author") return e(variables.ctx.author.bio);
        return "";
    }

    /** Numbered page links for a listing (nothing when there is one page). */
    public string function pagination(string previousLabel = "Newer", string nextLabel = "Older") {
        var p = variables.ctx.pagination;
        if (p.pages <= 1) return "";
        var r = variables.app.router;
        var html = '<nav class="pagination" aria-label="Pages"><ul>';
        if (p.page > 1) html &= '<li><a rel="prev" href="#attr(r.paged(p.base, p.page - 1))#">#e(arguments.previousLabel)#</a></li>';
        for (var i = 1; i <= p.pages; i++) {
            if (p.pages > 9 && i > 2 && i < p.pages - 1 && abs(i - p.page) > 2) {
                if (i == 3 || i == p.pages - 2) html &= '<li class="gap" aria-hidden="true">…</li>';
                continue;
            }
            html &= i == p.page ? '<li><span aria-current="page">#i#</span></li>' : '<li><a href="#attr(r.paged(p.base, i))#">#i#</a></li>';
        }
        if (p.page < p.pages) html &= '<li><a rel="next" href="#attr(r.paged(p.base, p.page + 1))#">#e(arguments.nextLabel)#</a></li>';
        return html & '</ul></nav>';
    }

    // ---------------------------------------------------------------- navigation

    public boolean function hasMenu(required string location) {
        return arrayLen(variables.app.options.get("menus." & arguments.location, [])) > 0;
    }

    /** A menu set in Appearance, Menus: <ul> with aria-current on the page being shown. */
    public string function menu(required string location, string class = "menu") {
        var items = variables.app.hooks.applyFilters("menu_items", variables.app.options.get("menus." & arguments.location, []), { location: arguments.location });
        if (!arrayLen(items)) return "";
        // The pages the menu links to (and their parents, for their addresses), read in one query each.
        var ids = menuPostIds(items);
        variables.app.content.preloadPosts(ids);
        var parents = [];
        for (var id in ids) { var p = variables.app.content.getPost(id); if (!isNull(local.p) && val(p.parent_id) > 0) arrayAppend(parents, p.parent_id); }
        variables.app.content.preloadPosts(parents);
        return menuList(items, arguments.class, 0);
    }

    private array function menuPostIds(required array items) {
        var out = [];
        for (var item in arguments.items) {
            if (!isStruct(item)) continue;
            if (val(item.postId ?: 0) > 0) arrayAppend(out, val(item.postId));
            if (isArray(item.children ?: "")) for (var c in menuPostIds(item.children)) arrayAppend(out, c);
        }
        return out;
    }

    /** One level of a menu; items with children get a nested <ul class="sub-menu"> (dropdowns in the theme). */
    private string function menuList(required array items, required string class, required numeric depth) {
        var current = variables.app.router.link(variables.ctx.route.path ?: "/");
        var html = '<ul class="#attr(arguments.class)#">';
        for (var item in arguments.items) {
            if (!isStruct(item)) continue;
            var href = menuHref(item);
            var children = isArray(item.children ?: "") && arguments.depth < 2 ? menuList(item.children, "sub-menu", arguments.depth + 1) : "";
            if (children == '<ul class="sub-menu"></ul>') children = "";
            if (!len(href) && !len(children)) continue;
            var here = len(href) && (reReplace(href, "^https?://[^/]+", "") == current || (href == "/" && isHome()));
            var label = e(item.label ?: "");
            var link = len(href)
                ? '<a href="#attr(href)#"#here ? ' aria-current="page"' : ''##(item.newTab ?: false) ? ' target="_blank" rel="noopener"' : ''#>#label#</a>'
                : '<span class="menu-label" tabindex="0">#label#</span>';
            html &= '<li#len(children) ? ' class="has-children"' : ''#>' & link & children & '</li>';
        }
        return html & '</ul>';
    }

    public string function searchForm(string placeholder = "Search…") {
        var action = variables.app.router.pretty() ? "/" : "/index.cfm";
        return '<form class="search-form" role="search" method="get" action="#attr(action)#"><label class="visually-hidden" for="dp-search">Search</label>'
            & '<input type="search" id="dp-search" name="s" value="#searchQuery()#" placeholder="#attr(arguments.placeholder)#"><button type="submit">Search</button></form>';
    }

    /** A visible breadcrumb trail (the same one search engines get as data). */
    public string function breadcrumbs() {
        var crumbs = variables.app.seo.breadcrumbs(variables.ctx);
        if (!arrayLen(crumbs)) return "";
        var html = '<nav class="breadcrumbs" aria-label="Breadcrumb"><ol><li><a href="/">Home</a></li>';
        for (var i = 1; i <= arrayLen(crumbs); i++) {
            html &= i == arrayLen(crumbs) ? '<li><span aria-current="page">#e(crumbs[i].name)#</span></li>' : '<li><a href="#attr(crumbs[i].url)#">#e(crumbs[i].name)#</a></li>';
        }
        return html & '</ol></nav>';
    }

    public string function showForm(required string slug) { return variables.app.forms.render(arguments.slug); }

    /** Share links for the post (the networks switched on in Settings, Social). */
    public string function share(any p, string heading = "Share") {
        var x = postOf(arguments);
        var pageUrl = variables.app.siteUrl() & variables.app.router.postUrl(x);
        var img = variables.app.media.get(val(x.featured_media_id));
        var links = variables.app.social.shareLinks(pageUrl, x.title, isNull(local.img) || variables.app.media.isVector(img) ? "" : variables.app.siteUrl() & variables.app.media.shareUrl(img));
        if (!arrayLen(links)) return "";
        var html = '<div class="share"><span class="share-label">#e(arguments.heading)#</span><ul>';
        for (var l in links) html &= '<li><a class="share-#l.id#" href="#attr(l.href)#" target="_blank" rel="noopener nofollow">#e(l.label)#</a></li>';
        return html & '</ul></div>';
    }

    /** The site's social profiles as links (rel="me", for verification on Mastodon and others). */
    public string function socialLinks() {
        var list = variables.app.social.profiles();
        if (!arrayLen(list)) return "";
        var html = '<ul class="social-links">';
        for (var p in list) html &= '<li><a class="social-#p.network#" href="#attr(p.url)#" rel="me noopener" target="_blank">#e(p.label)#</a></li>';
        return html & '</ul>';
    }

    // ---------------------------------------------------------------- escaping

    public string function e(any text = "") { return variables.app.util.e(arguments.text); }
    public string function attr(any text = "") { return variables.app.util.attr(arguments.text); }

    // ---------------------------------------------------------------- helpers

    private struct function postOf(required struct args) {
        if (structKeyExists(arguments.args, "p") && isStruct(arguments.args.p)) return arguments.args.p;
        if (structKeyExists(variables.ctx, "post") && isStruct(variables.ctx.post)) return variables.ctx.post;
        throw(type = "DotCFPress.Template", message = "No post here: pass one (dp.title(p))");
    }

    private array function termLinks(required struct post, required string taxonomy) {
        var out = [];
        for (var t in variables.app.content.termsOf(arguments.post.id, arguments.taxonomy))
            arrayAppend(out, { name: e(t.name), url: attr(variables.app.router.termUrl(t)), slug: t.slug });
        return out;
    }

    private string function menuHref(required struct item) {
        if (val(arguments.item.postId ?: 0) > 0) {
            var p = variables.app.content.getPost(val(arguments.item.postId));
            return isNull(local.p) || p.status != "published" ? "" : variables.app.router.postUrl(p);
        }
        if (val(arguments.item.termId ?: 0) > 0) {
            var t = variables.app.content.getTermById(val(arguments.item.termId));
            return isNull(local.t) ? "" : variables.app.router.termUrl(t);
        }
        var u = trim(arguments.item.url ?: "");
        if (reFindNoCase("^\s*javascript:", u)) return "";
        return left(u, 1) == "/" ? variables.app.router.link(u) : u;
    }

}
