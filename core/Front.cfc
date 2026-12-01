/**
 * Every public request: works out what was asked for, handles form posts, and has the theme render it (or sends
 * the feed, a sitemap, robots.txt or llms.txt). Reached through /index.cfm: rewritten to it by the site's URL rewrite
 * rules (/hello-world/, see Router), directly (/index.cfm/hello-world/), or as the site's error page for a status.
 */
component {

    public any function init(required any app) {
        variables.app = arguments.app;
        return this;
    }

    public void function handle(boolean force404 = false) {
        var app = variables.app;
        var path = "/";
        var viaErrorPage = false;
        var failure = {};
        try {
            if (structKeyExists(dotcf, "error") && isStruct(dotcf.error)) failure = dotcf.error;
        } catch (any ignored) {}

        if (!structIsEmpty(failure)) {
            viaErrorPage = true;
            path = failure.path ?: "/";
            if (val(failure.statusCode) >= 500 || (val(failure.statusCode) != 404 && val(failure.statusCode) >= 400)) {
                // The site sends other errors here too: the theme's error page with that status.
                renderError(val(failure.statusCode), failure);
                return;
            }
            app.router.notePrettyLinksWork();
        } else if (len(cgi.http_x_original_url)) {
            // Rewritten to /index.cfm by the site's URL rewrite rules (the front controller rule): the path asked for.
            path = urlDecode(listFirst(cgi.http_x_original_url, "?"));
            app.router.notePrettyLinksWork();
        } else if (len(cgi.path_info) && cgi.path_info != cgi.script_name) {
            path = cgi.path_info;
        }

        if (!app.isReady()) {
            notInstalled();
            return;
        }

        if (arguments.force404) {
            render({ route: { type: "notfound", page: 1, path: path } }, 404);
            return;
        }

        // A form of the site posted to this page.
        if (cgi.request_method == "POST" && structKeyExists(form, "dp_form")) {
            var outcome = app.forms.handleSubmission(form, path);
            if (outcome.ok && len(outcome.redirect)) {
                cflocation(url = outcome.redirect, addtoken = false, statuscode = 303);
            }
            request.dpFormState = request.dpFormState ?: {};
            request.dpFormState[outcome.slug] = outcome;
        }

        var route = app.router.resolve(path, url);
        app.hooks.doAction("template_redirect", { route: route });

        switch (route.type) {
            case "redirect":
                cflocation(url = route.to, addtoken = false, statuscode = route.code);
                return;
            case "robots":
                send("text/plain; charset=utf-8", app.seo.robotsTxt());
                return;
            case "llms":
                if (!app.options.get("robots.llmsTxt", true)) break;
                send("text/plain; charset=utf-8", app.seo.llmsTxt());
                return;
            case "sitemap":
                if (!app.options.get("sitemap.enabled", true)) break;
                send("application/xml; charset=utf-8", app.seo.sitemapIndex());
                return;
            case "sitemapPart":
                if (!app.options.get("sitemap.enabled", true)) break;
                var xml = app.seo.sitemapPart(route.part, route.page);
                if (len(xml)) { send("application/xml; charset=utf-8", xml); return; }
                route = { type: "notfound", page: 1, path: path };
                break;
            case "feed":
                if (!app.options.get("feed.enabled", true)) break;
                send("application/rss+xml; charset=utf-8", app.seo.rss());
                return;
            case "apiCatalog":
                // /.well-known/api-catalog (RFC 9727) has no file extension, so the server can't serve it as a file
                // with its type: the site's rewrite rules send it here and it goes out as a linkset.
                var catalog = expandPath("/.well-known/api-catalog");
                if (!fileExists(catalog)) break;
                send('application/linkset+json; profile="https://www.rfc-editor.org/info/rfc9727"', fileRead(catalog, "utf-8"));
                return;
        }

        // A special route switched off in the settings: there is nothing at that address.
        if (listFindNoCase("robots,llms,sitemap,sitemapPart,feed,apiCatalog", route.type)) route = { type: "notfound", page: 1, path: path };
        var ctx = build(route);
        render(ctx, ctx.route.type == "notfound" ? 404 : 200);
    }

    /** The posts, page, term and paging a route shows. */
    public struct function build(required struct route) {
        var app = variables.app;
        var ctx = { route: arguments.route, posts: [], query: "", pagination: { page: arguments.route.page, pages: 1, total: 0, perPage: 10, base: "/" } };
        var perPage = val(app.options.get("site.postsPerPage", 10));
        ctx.pagination.perPage = perPage;
        var r = arguments.route;
        var list = {};
        switch (r.type) {
            case "comingSoon":
                // Only what the visitor may see of it: never ctx.post, so nothing of the draft reaches the page or its tags.
                ctx.upcoming = { title: r.upcoming.title, type: r.upcoming.type };
                break;
            case "single":
            case "page":
                ctx.post = r.post;
                ctx.posts = [r.post];
                break;
            case "home":
            case "posts":
                list = app.content.listPosts({ type: "post", status: "published", page: r.page, perPage: perPage });
                ctx.pagination.base = r.type == "posts" ? app.router.postUrl(r.post) : "/";
                if (r.type == "posts") ctx.post = r.post;
                break;
            case "category":
            case "tag":
                ctx.term = r.term;
                list = app.content.listPosts({ type: "post", status: "published", termId: r.term.id, page: r.page, perPage: perPage });
                ctx.pagination.base = app.router.termUrl(r.term);
                break;
            case "taxonomy":
                ctx.term = r.term;
                list = app.content.listPosts({ type: arrayToList(app.types.taxonomy(r.taxonomy).types), status: "published", termId: r.term.id, page: r.page, perPage: perPage });
                ctx.pagination.base = app.router.termUrl(r.term);
                break;
            case "typeArchive":
                list = app.content.listPosts({ type: r.postType, status: "published", page: r.page, perPage: perPage });
                ctx.pagination.base = "/" & app.types.get(r.postType).base & "/";
                break;
            case "author":
                ctx.author = r.author;
                list = app.content.listPosts({ type: "post", status: "published", authorId: r.author.id, page: r.page, perPage: perPage });
                ctx.pagination.base = app.router.authorUrl(r.author);
                break;
            case "search":
                ctx.query = r.query;
                list = app.content.listPosts({ type: "public", status: "published", search: r.query, page: r.page, perPage: perPage });
                ctx.pagination.base = app.router.searchUrl(r.query);
                break;
        }
        if (!structIsEmpty(list)) {
            ctx.posts = list.items;
            ctx.pagination.total = list.total;
            ctx.pagination.pages = list.pages;
            // Past the last page of a listing: nothing here (decided in render, as a template may page by its own size).
            if (r.page > 1 && r.page > list.pages) ctx.pastLast = true;
        }
        return ctx;
    }

    public void function render(required struct ctx, numeric status = 200) {
        var app = variables.app;
        if (structKeyExists(request, "dpForceStatus")) arguments.status = request.dpForceStatus;
        if (!structKeyExists(arguments.ctx, "posts")) arguments.ctx = build(arguments.ctx.route);
        var html = app.themes.render(arguments.ctx);
        var r = arguments.ctx.route;
        var paged = arguments.ctx.pagination.paged ?: false;
        // Past the last page: of the template's own pages (dp.paging), else of the listing; a page that doesn't page has one.
        var past = paged ? r.page > arguments.ctx.pagination.pages : (r.type == "page" || (arguments.ctx.pastLast ?: false));
        if (r.page > 1 && past) {
            render({ route: { type: "notfound", page: 1, path: r.path } }, 404);
            return;
        }
        cfheader(statuscode = arguments.status);
        cfcontent(type = "text/html; charset=utf-8", reset = true);
        // Coming soon: not kept by caches, so the article shows as soon as it is published.
        if (r.type == "comingSoon") cfheader(name = "Cache-Control", value = "no-cache, max-age=0");
        if (arguments.status == 200) {
            var links = app.seo.linkHeader();
            if (len(links)) cfheader(name = "Link", value = links);
        }
        writeOutput(html);
    }

    public void function renderError(required numeric status, struct failure = {}) {
        var ctx = { route: { type: "error", page: 1, path: arguments.failure.path ?: "/", status: arguments.status }, posts: [],
                    pagination: { page: 1, pages: 1, total: 0, perPage: 10, base: "/" }, error: arguments.failure, query: "" };
        if (!variables.app.isReady()) {
            cfheader(statuscode = arguments.status);
            writeOutput("<!doctype html><title>#arguments.status#</title><h1>#arguments.status#</h1>");
            return;
        }
        cfheader(statuscode = arguments.status);
        cfcontent(type = "text/html; charset=utf-8", reset = true);
        writeOutput(variables.app.themes.render(ctx));
    }

    private void function send(required string type, required string body) {
        cfheader(statuscode = 200);
        cfcontent(type = arguments.type, reset = true);
        writeOutput(arguments.body);
    }

    private void function notInstalled() {
        var app = variables.app;
        cfheader(statuscode = 503);
        cfheader(name = "Retry-After", value = "300");
        cfcontent(type = "text/html; charset=utf-8", reset = true);
        var reason = len(app.dbError) ? app.dbError : "DotCFPress is not set up yet.";
        writeOutput('<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
            & '<title>Not set up yet</title><meta name="robots" content="noindex">'
            & '<style>body{font:16px/1.6 system-ui,sans-serif;max-width:40rem;margin:4rem auto;padding:0 1rem;color:##222}code{background:##f2f2f2;padding:.1em .3em;border-radius:4px}</style>'
            & '</head><body><h1>This site is being set up</h1><p>#encodeForHTML(reason)#</p>'
            & '<p>Administrators: open <a href="/dp-admin/setup.cfm">/dp-admin/setup.cfm</a>.</p></body></html>');
    }

}
