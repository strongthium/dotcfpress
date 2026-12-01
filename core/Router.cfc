/**
 * URLs: what a path means, and the path of each post, page, term and listing.
 *
 * Pretty links (/hello-world/) need the site's URL rewriting: in DotCF, Sites, the site, URL rewrite, switch it on and
 * add the "Front controller" rule (paths that are not a file or folder go to /index.cfm). Files that exist are served
 * as they are; DotCFPress answers the rest, with 404 only for what it does not have. Without the rule links take the
 * /index.cfm/hello-world/ form, which always works. Settings, General, Pretty links: auto (pretty once DotCFPress has
 * seen a rewritten request), on, off.
 */
component {

    public any function init(required any app) {
        variables.app = arguments.app;
        return this;
    }

    // ---------------------------------------------------------------- building URLs

    public boolean function pretty() {
        var mode = variables.app.options.get("site.prettyLinks", "auto");
        if (mode == "on") return true;
        if (mode == "off") return false;
        return variables.app.options.get("system.prettyDetected", false) == true;
    }

    /** Called when a request reached DotCFPress through a rewrite (or the site's 404 page). */
    public void function notePrettyLinksWork() {
        if (variables.app.isReady() && variables.app.options.get("system.prettyDetected", false) != true) {
            variables.app.options.set("system.prettyDetected", true);
        }
    }

    /** A site path ("/hello-world/") as a link, in the form the site supports. */
    public string function link(string path = "/") {
        var p = "/" & reReplace(arguments.path, "^/+", "");
        if (pretty() || p == "/" || left(p, 2) == "/?") return p;
        return "/index.cfm" & p;
    }

    public string function absolute(string path = "/") {
        var p = arguments.path;
        if (reFindNoCase("^https?://", p)) return p;
        return variables.app.siteUrl() & link(p);
    }

    public string function home() { return "/"; }

    /**
     * Where a link on the site really ends up, written as the canonical address: redirects followed (an old slug, a
     * renamed picture), /blog/<slug> to the post's own address, the trailing slash added. A link to a post not yet
     * published goes to the address it will have. "" when the path is a file that exists, already canonical, or
     * leads nowhere known.
     */
    public string function finalPath(required string path) {
        var p = arguments.path;
        var tail = "";
        var at = reFind("[?##]", p);
        if (at) { tail = mid(p, at, len(p)); p = left(p, at - 1); }
        if (!len(p) || left(p, 1) != "/" || left(p, 2) == "//" || reFindNoCase("^/dp-admin(/|$)", p)) return "";
        var start = p;
        var app = variables.app;
        for (var hop = 1; hop <= 6; hop++) {
            var isFile = reFind("\.[A-Za-z0-9]{2,5}$", p) > 0;
            if (isFile && fileExists(app.path(mid(p, 2, len(p))))) return p == start ? "" : p & tail;
            var r = resolve(p, {});
            if (r.type == "redirect") {
                p = reReplace(r.to, "^https?://[^/]+", "");
                at = reFind("[?##]", p);
                if (at) { tail = mid(p, at, len(p)); p = left(p, at - 1); }
                continue;
            }
            var own = "";
            switch (r.type) {
                case "single": case "page": case "posts": own = postUrl(r.post); break;
                case "category": case "tag": case "taxonomy": own = termUrl(r.term); break;
                case "typeArchive": own = "/" & app.types.get(r.postType).base & "/"; break;
                case "home": own = "/"; break;
                case "notfound":
                    if (isFile) return p == start ? "" : p & tail;
                    // A post not published yet, linked by its slug: the address it will have.
                    var segs = listToArray(p, "/");
                    if (!arrayLen(segs)) return "";
                    var draft = app.content.getBySlug(segs[arrayLen(segs)]);
                    if (isNull(local.draft) || draft.status == "trash") return p == start ? "" : p & tail;
                    own = postPath(draft);
                    break;
                default: return p == start ? "" : p & tail;
            }
            own = reReplace(own, "^https?://[^/]+", "");
            if (val(r.page ?: 1) > 1) own = paged(own, r.page);
            return own == start ? "" : own & tail;
        }
        return "";
    }

    public string function postPath(required struct post) {
        if (arguments.post.type == "page") return pagePath(arguments.post);
        if (arguments.post.type != "post") {
            // Other types: /base/slug/ (a portfolio project: /portfolio-item/kitchen/).
            var t = variables.app.types.get(arguments.post.type);
            return "/" & (len(t.base) ? t.base & "/" : "") & arguments.post.slug & "/";
        }
        var structure = variables.app.options.get("site.permalinks", "/%postname%/");
        var d = variables.app.util.parseDbDate(len(arguments.post.published_at ?: "") ? arguments.post.published_at : arguments.post.created_at);
        if (!isDate(d)) d = now();
        var p = structure;
        p = replaceNoCase(p, "%postname%", arguments.post.slug, "all");
        p = replaceNoCase(p, "%post_id%", arguments.post.id, "all");
        p = replaceNoCase(p, "%year%", year(d), "all");
        p = replaceNoCase(p, "%monthnum%", numberFormat(month(d), "00"), "all");
        p = replaceNoCase(p, "%day%", numberFormat(day(d), "00"), "all");
        if (findNoCase("%category%", p)) {
            var cats = variables.app.content.termsOf(arguments.post.id, "category");
            p = replaceNoCase(p, "%category%", arrayLen(cats) ? cats[1].slug : "uncategorized", "all");
        }
        return reReplace("/" & p & "/", "/{2,}", "/", "all");
    }

    public string function postUrl(required struct post) {
        if (arguments.post.type == "page" && variables.app.options.get("site.homepage") == "page"
            && val(variables.app.options.get("site.homepagePageId", 0)) == arguments.post.id) return link("/");
        return link(postPath(arguments.post));
    }

    public string function pagePath(required struct page) {
        var parts = [arguments.page.slug];
        var parent = val(arguments.page.parent_id ?: 0);
        for (var guard = 0; parent > 0 && guard < 10; guard++) {
            var p = variables.app.content.getPost(parent);
            if (isNull(local.p)) break;
            arrayPrepend(parts, p.slug);
            parent = val(p.parent_id);
        }
        return "/" & arrayToList(parts, "/") & "/";
    }

    public string function termUrl(required struct term) {
        var tax = variables.app.types.taxonomy(arguments.term.taxonomy);
        return link("/" & (len(tax.base) ? tax.base : arguments.term.taxonomy) & "/" & arguments.term.slug & "/");
    }

    public string function authorUrl(required struct user) { return link("/author/" & arguments.user.slug & "/"); }

    public string function searchUrl(string q = "") {
        return (pretty() ? "/" : "/index.cfm") & "?s=" & encodeForURL(arguments.q);
    }

    public string function postsPageUrl() {
        var id = val(variables.app.options.get("site.postsPageId", 0));
        if (variables.app.options.get("site.homepage") == "page" && id > 0) {
            var p = variables.app.content.getPost(id);
            if (!isNull(local.p)) return postUrl(p);
        }
        return link("/");
    }

    /** Page n of a listing whose first page is at base. */
    public string function paged(required string base, required numeric page) {
        var b = reReplace(arguments.base, "page/\d+/$", "");
        var q = "";
        if (find("?", b)) { q = "?" & listRest(b, "?"); b = listFirst(b, "?"); }
        if (arguments.page <= 1) return b & q;
        if (!pretty() && b == "/") b = "/index.cfm/";
        return reReplace(b, "/?$", "/") & "page/" & arguments.page & "/" & q;
    }

    // ---------------------------------------------------------------- resolving

    /**
     * What a path asks for: {type, ...}. Types: home, posts, single, page, category, tag, author, search, feed,
     * sitemap, sitemapPart, robots, llms, apiCatalog, redirect, notfound. page is the listing page (1 = first).
     */
    public struct function resolve(required string path, struct params = {}) {
        var raw = reReplace(arguments.path, "[?##].*$", "");
        var segments = listToArray(raw, "/");
        var route = { type: "notfound", page: 1, path: raw };
        if (structKeyExists(arguments.params, "s") && len(trim(arguments.params.s)) && arrayLen(segments) <= 2) {
            route.type = "search";
            route.query = left(trim(arguments.params.s), 200);
            route.page = pageParam(segments, arguments.params);
            return route;
        }

        // The administration is never a page here, whatever reached this point (a hidden /dp-admin/ request).
        if (arrayLen(segments) && lCase(segments[1]) == "dp-admin") return route;

        // page/N at the end
        if (arrayLen(segments) >= 2 && lCase(segments[arrayLen(segments) - 1]) == "page" && isNumeric(segments[arrayLen(segments)])) {
            route.page = max(1, int(segments[arrayLen(segments)]));
            arrayDeleteAt(segments, arrayLen(segments));
            arrayDeleteAt(segments, arrayLen(segments));
            // Page 1 is the listing's own address: /blog/page/1/ goes to /blog/.
            if (route.page == 1) return { type: "redirect", to: link("/" & arrayToList(segments, "/") & (arrayLen(segments) ? "/" : "")), code: 301, page: 1, path: raw };
        }

        var n = arrayLen(segments);
        if (n == 0) {
            if (variables.app.options.get("site.homepage") == "page" && val(variables.app.options.get("site.homepagePageId", 0)) > 0) {
                var front = variables.app.content.getPost(val(variables.app.options.get("site.homepagePageId")));
                if (!isNull(local.front) && front.status == "published") return { type: "page", page: 1, post: front, isFront: true, path: raw };
            }
            route.type = "home";
            return route;
        }

        var first = lCase(segments[1]);
        if (n == 1) {
            switch (first) {
                case "robots.txt": return { type: "robots", page: 1, path: raw };
                case "llms.txt": return { type: "llms", page: 1, path: raw };
                case "sitemap.xml": return { type: "sitemap", page: 1, path: raw };
                case "feed": case "rss": case "feed.xml": return { type: "feed", page: 1, path: raw };
            }
            if (reFindNoCase("^sitemap-[a-z0-9_-]+\.xml$", first)) {
                // sitemap-posts.xml, sitemap-posts-2.xml, sitemap-portfolio-category.xml
                var partName = reReplaceNoCase(first, "^sitemap-|\.xml$", "", "all");
                var partPage = 1;
                if (reFind("-\d+$", partName)) { partPage = val(listLast(partName, "-")); partName = reReplace(partName, "-\d+$", ""); }
                return { type: "sitemapPart", part: lCase(partName), page: partPage, path: raw };
            }
        }
        if (n == 2 && first == ".well-known" && lCase(segments[2]) == "api-catalog") return { type: "apiCatalog", page: 1, path: raw };
        if (n == 2 && (first == "category" || first == "tag")) {
            var term = variables.app.content.getTerm(first == "category" ? "category" : "tag", segments[2]);
            if (!isNull(local.term)) return { type: first, page: route.page, term: term, path: raw };
            return route;
        }
        // Another type's item (/portfolio-item/slug/), a term of another taxonomy (/portfolio-category/slug/), a type's listing (/portfolio-item/).
        var ofType = variables.app.types.byBase(first);
        if (n == 2 && !structIsEmpty(ofType)) {
            var item = variables.app.content.getBySlug(segments[2], ofType.key);
            if (!isNull(local.item) && item.status == "published" && !isFuture(item)) return { type: "single", page: 1, post: item, path: raw };
        }
        if (n == 1 && !structIsEmpty(ofType) && ofType.archive && isNull(variables.app.content.getPageByPath(segments)))
            return { type: "typeArchive", postType: ofType.key, page: route.page, path: raw };
        var ofTax = variables.app.types.taxonomyByBase(first);
        if (n == 2 && !structIsEmpty(ofTax) && !listFind("category,tag", ofTax.key)) {
            var t2 = variables.app.content.getTerm(ofTax.key, segments[2]);
            if (!isNull(local.t2)) return { type: "taxonomy", taxonomy: ofTax.key, page: route.page, term: t2, path: raw };
        }
        if (n == 2 && first == "author") {
            var user = variables.app.users.getBySlug(segments[2]);
            if (!isNull(local.user)) return { type: "author", page: route.page, author: user, path: raw };
            return route;
        }
        if (n == 2 && first == "search") return { type: "search", query: urlDecode(segments[2]), page: route.page, path: raw };

        // A page by its path (parent/child/), then a post by its slug (the last part of any permalink structure).
        var page = variables.app.content.getPageByPath(segments);
        if (!isNull(local.page)) {
            if (val(variables.app.options.get("site.postsPageId", 0)) == page.id && variables.app.options.get("site.homepage") == "page")
                return { type: "posts", page: route.page, post: page, path: raw };
            return { type: "page", page: route.page, post: page, path: raw };
        }
        var post = variables.app.content.getBySlug(segments[n], "post");
        if (!isNull(local.post) && post.status == "published" && !isFuture(post)) {
            // Another permalink spelling of a post: send it to its own.
            var own = postPath(post);
            if (lCase(own) != lCase(reReplace("/" & arrayToList(segments, "/") & "/", "/{2,}", "/", "all")))
                return { type: "redirect", to: link(own), code: 301, page: 1, path: raw };
            return { type: "single", page: 1, post: post, path: raw };
        }

        var redirect = variables.app.content.findRedirect(raw);
        if (!isNull(local.redirect)) return { type: "redirect", to: redirect.to_path, code: redirect.code, page: 1, path: raw };

        // Something not published yet that the site already links to: "coming soon" rather than not found.
        var upcoming = route.page == 1 ? upcomingAt(segments) : javacast("null", "");
        if (!isNull(local.upcoming)) {
            var at = postPath(upcoming);
            if (lCase(at) != lCase(reReplace("/" & arrayToList(segments, "/") & "/", "/{2,}", "/", "all")))
                return { type: "redirect", to: link(at), code: 302, page: 1, path: raw };
            return { type: "comingSoon", upcoming: upcoming, page: 1, path: raw };
        }
        return route;
    }

    /**
     * A draft (or a post scheduled for later) of a public type whose slug ends the path, when a published post or page
     * links to its address; else null. Without such a link its address stays not found.
     */
    private any function upcomingAt(required array segments) {
        var app = variables.app;
        if (!arrayLen(arguments.segments)) return javacast("null", "");
        var p = app.content.getBySlug(arguments.segments[arrayLen(arguments.segments)]);
        if (isNull(local.p) || !app.types.exists(p.type) || !app.types.get(p.type).public) return javacast("null", "");
        if (p.status != "draft" && !(p.status == "published" && isFuture(p))) return javacast("null", "");
        return arrayLen(app.content.linkingTo(postPath(p), p.id, 1)) ? p : javacast("null", "");
    }

    public boolean function isFuture(required struct post) {
        var d = variables.app.util.parseDbDate(arguments.post.published_at);
        return isDate(d) && d > now();
    }

    private numeric function pageParam(required array segments, required struct params) {
        if (structKeyExists(arguments.params, "paged") && isNumeric(arguments.params.paged)) return max(1, int(arguments.params.paged));
        if (arrayLen(arguments.segments) == 2 && lCase(arguments.segments[1]) == "page" && isNumeric(arguments.segments[2])) return max(1, int(arguments.segments[2]));
        return 1;
    }

}
