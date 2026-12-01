/**
 * Search and sharing, built in: titles and descriptions, canonical links, robots meta, Open Graph and Twitter cards,
 * schema.org JSON-LD (WebSite with search, Organization or Person, Article/WebPage, breadcrumbs), XML sitemaps with
 * images, robots.txt, llms.txt, the RSS feed, and the editor's SEO checks.
 */
component {

    public any function init(required any app) {
        variables.app = arguments.app;
        return this;
    }

    // ---------------------------------------------------------------- page head

    public string function documentTitle(required struct ctx) {
        var app = variables.app;
        var o = app.options;
        var site = o.get("site.title", "");
        var sep = o.get("seo.separator", "–");
        var r = arguments.ctx.route;
        var title = "";
        var template = o.get("seo.titleTemplate", "{title} {sep} {site}");
        switch (r.type) {
            case "home":
                template = o.get("seo.homeTitle", "{site} {sep} {tagline}");
                break;
            case "single": case "page": case "posts":
                var p = arguments.ctx.post;
                if (structKeyExists(r, "isFront") && r.isFront && !len(p.seo_title)) template = o.get("seo.homeTitle", "{site} {sep} {tagline}");
                else if (len(trim(p.seo_title))) template = p.seo_title;
                title = p.title;
                break;
            case "category": case "tag": case "taxonomy":
                // A term under another carries its parent's name ("Painted Cabinets – Kitchen Reface"), so two terms
                // of the same name under different parents don't share a title.
                title = arguments.ctx.term.name;
                if (val(arguments.ctx.term.parent_id) > 0) {
                    var parent = app.content.getTermById(val(arguments.ctx.term.parent_id));
                    if (!isNull(local.parent)) title &= " " & sep & " " & parent.name;
                }
                break;
            case "typeArchive":
                title = app.types.get(r.postType).label;
                break;
            case "author":
                title = arguments.ctx.author.name;
                break;
            case "search":
                title = "Search results for “" & arguments.ctx.query & "”";
                break;
            case "error":
                title = "Something went wrong";
                break;
            case "comingSoon":
                title = arguments.ctx.upcoming.title & " " & sep & " Coming soon";
                break;
            default:
                title = "Page not found";
        }
        var paged = r.page > 1 && !listFind("notfound,error", r.type);
        if (paged) title &= " " & sep & " Page " & r.page;
        var out = replaceList(template, "{title},{site},{sep},{tagline}", "#title#,#site#,#sep#,#o.get('site.tagline', '')#");
        out = trim(reReplace(out, "\s+", " ", "all"));
        out = reReplace(out, "^[#sep#\s]+|[#sep#\s]+$", "", "all");
        // A title written for the page (no {title} in it) still says which page of a listing this is.
        if (paged && !findNoCase("Page " & r.page, out)) out &= " " & sep & " Page " & r.page;
        return app.hooks.applyFilters("document_title", out, { ctx: arguments.ctx });
    }

    public string function description(required struct ctx) {
        var app = variables.app;
        var r = arguments.ctx.route;
        var d = "";
        if (structKeyExists(arguments.ctx, "post") && listFind("single,page,posts", r.type)) {
            var p = arguments.ctx.post;
            d = len(trim(p.seo_description)) ? p.seo_description : app.content.excerptOf(p, 60);
            if (structKeyExists(r, "isFront") && r.isFront && !len(trim(p.seo_description)) && len(app.options.get("seo.homeDescription", ""))) d = app.options.get("seo.homeDescription");
        } else if (r.type == "home") {
            d = len(app.options.get("seo.homeDescription", "")) ? app.options.get("seo.homeDescription") : app.options.get("site.tagline", "");
        } else if (listFind("category,tag", r.type)) {
            d = len(arguments.ctx.term.description) ? arguments.ctx.term.description : "Articles about " & arguments.ctx.term.name & ".";
        } else if (r.type == "taxonomy") {
            var kinds = arrayToList(arrayMap(app.types.taxonomy(r.taxonomy).types, function(k) { return lCase(app.types.get(k).label); }), " and ");
            d = len(arguments.ctx.term.description) ? arguments.ctx.term.description
                : arguments.ctx.term.name & ": " & kinds & " from " & app.options.get("site.title", "") & ".";
        } else if (r.type == "typeArchive") {
            d = app.types.get(r.postType).label & " from " & app.options.get("site.title", "") & ". " & app.options.get("site.tagline", "");
        } else if (r.type == "author") {
            d = arguments.ctx.author.bio;
        }
        return app.util.truncateChars(app.util.stripHtml(d), 160);
    }

    public string function canonical(required struct ctx) {
        var app = variables.app;
        var r = arguments.ctx.route;
        var path = "";
        switch (r.type) {
            case "single": case "page": case "posts":
                if (len(trim(arguments.ctx.post.canonical))) return trim(arguments.ctx.post.canonical);
                path = app.router.postUrl(arguments.ctx.post);
                // A listing, or a page whose template lists things over several pages (dp.paging): /blog/page/2/
                if (r.type != "single") path = app.router.paged(path, r.page);
                break;
            case "home": path = app.router.paged("/", r.page); break;
            case "category": case "tag": case "taxonomy": path = app.router.paged(app.router.termUrl(arguments.ctx.term), r.page); break;
            case "typeArchive": path = app.router.paged("/" & app.types.get(r.postType).base & "/", r.page); break;
            case "author": path = app.router.paged(app.router.authorUrl(arguments.ctx.author), r.page); break;
            default: return "";
        }
        return app.siteUrl() & path;
    }

    public boolean function noindex(required struct ctx) {
        var o = variables.app.options;
        var r = arguments.ctx.route;
        if (listFind("notfound,error,comingSoon", r.type)) return true;
        if (r.type == "search") return o.get("seo.noindexSearch", true);
        // An author's page repeats the blog when one person writes it: kept out unless Settings, SEO says otherwise.
        if (r.type == "author") return o.get("seo.noindexArchives", false) || o.get("seo.noindexAuthors", true);
        if (listFind("category,tag,taxonomy,typeArchive", r.type)) return o.get("seo.noindexArchives", false);
        if (structKeyExists(arguments.ctx, "post") && listFind("single,page,posts", r.type)) return arguments.ctx.post.noindex == 1;
        return false;
    }

    /**
     * The Google tag (Settings, Code), cleaned: {id, path, also: [ids], load: "now" or "interaction", gtm, src}. id is
     * empty when no valid tag is set. path is the tag's measurement path in DotCF's Google tag gateway (Sites, the site,
     * Proxied paths), /metrics/ form, or empty to load from www.googletagmanager.com.
     */
    public struct function googleTag(struct cfg) {
        var c = isNull(arguments.cfg) ? variables.app.options.get("code.googleTag", {}) : arguments.cfg;
        if (!isStruct(c)) c = {};
        var id = uCase(trim(c.id ?: ""));
        if (!reFind("^(G|AW|GT|DC|GTM)-[A-Z0-9]{4,20}$", id)) id = "";
        var at = reReplace(reReplace(trim(c.path ?: ""), "\\", "/", "all"), "/+$", "");
        if (len(at) && left(at, 1) != "/") at = "/" & at;
        at = len(at) && reFind("^(/[A-Za-z0-9._~-]+)+$", at) ? at & "/" : "";
        var also = [];
        for (var x in listToArray(uCase(c.also ?: ""), ", ;#chr(10)##chr(13)##chr(9)#")) {
            if (reFind("^(G|AW|GT|DC)-[A-Z0-9]{4,20}$", x) && x != id && !arrayFind(also, x)) arrayAppend(also, x);
        }
        var gtm = left(id, 4) == "GTM-";
        // Google Ads conversion for clicks on a phone number: its send_to (AW-123456789/label).
        var call = trim(c.call ?: "");
        if (gtm || !reFind("^AW-[0-9]{4,20}/[A-Za-z0-9_-]{4,40}$", call)) call = "";
        return { id: id, path: at, also: gtm ? [] : also, load: (c.load ?: "now") == "interaction" ? "interaction" : "now", gtm: gtm, call: call,
            src: len(at) ? (gtm ? at & "?id=" & id : at) : (gtm ? "https://www.googletagmanager.com/gtm.js?id=" & id : "https://www.googletagmanager.com/gtag/js?id=" & id) };
    }

    /**
     * The Google tag for the top of <head>: Google's own snippet (gtag.js, or Tag Manager's), loading from the
     * measurement path when there is one. With load "interaction", gtag() works at once but the script waits for the
     * visitor's first tap, scroll, key or mouse move, or loads at once after a form is sent (dp_sent), so the
     * conversion is measured; window.dpGoogleTag() loads it on demand.
     */
    public string function googleTagSnippet(struct cfg) {
        var t = isNull(arguments.cfg) ? googleTag() : googleTag(arguments.cfg);
        if (!len(t.id)) return "";
        var util = variables.app.util;
        var nl = chr(10);
        var later = t.load == "interaction";
        var loader = later
            ? "  (function(){var d=0,ev=['pointerdown','pointermove','keydown','touchstart','scroll','wheel'],o={passive:true,capture:true};" & nl
                & "  function load(){if(d)return;d=1;ev.forEach(function(e){removeEventListener(e,load,o);});var s=document.createElement('script');s.async=true;s.src=#util.js(t.src)#;document.head.appendChild(s);}" & nl
                & "  window.dpGoogleTag=load;if(/[?&]dp_sent=/.test(location.search))load();else ev.forEach(function(e){addEventListener(e,load,o);});})();" & nl
            : "";
        if (t.gtm) {
            if (later) return "<!-- Google Tag Manager -->" & nl & "<script>" & nl & "  window.dataLayer=window.dataLayer||[];dataLayer.push({'gtm.start':new Date().getTime(),event:'gtm.js'});" & nl & loader & "</script>" & nl & "<!-- End Google Tag Manager -->";
            return "<!-- Google Tag Manager -->" & nl & "<script>(function(w,d,s,l,i){w[l]=w[l]||[];w[l].push({'gtm.start':" & nl
                & "new Date().getTime(),event:'gtm.js'});var f=d.getElementsByTagName(s)[0]," & nl
                & "j=d.createElement(s),dl=l!='dataLayer'?'&l='+l:'';j.async=true;j.src=" & nl
                & util.js(len(t.path) ? t.path & "?id=" : "https://www.googletagmanager.com/gtm.js?id=") & "+i+dl;f.parentNode.insertBefore(j,f);" & nl
                & "})(window,document,'script','dataLayer','#t.id#');</script>" & nl & "<!-- End Google Tag Manager -->";
        }
        var out = "<!-- Google tag (gtag.js) -->" & nl;
        if (!later) out &= '<script async src="#util.attr(t.src)#"></script>' & nl;
        out &= "<script>" & nl & "  window.dataLayer = window.dataLayer || [];" & nl & "  function gtag(){dataLayer.push(arguments);}" & nl & "  gtag('js', new Date());" & nl;
        var ids = arrayMerge([t.id], t.also);
        for (var cid in ids) out &= "  gtag('config', '#cid#');" & nl;
        out &= loader;
        // Clicks on phone links (tel:): a click_to_call event for Analytics and, when set, the Ads conversion. The call
        // waits for the conversion to be sent (at most 0.8 s), as Google's own snippet for phone clicks does.
        var ga = arrayLen(arrayFilter(ids, function(x) { return left(x, 2) == "G-"; })) > 0;
        if (ga || len(t.call)) {
            out &= "  document.addEventListener('click',function(e){var a=e.target.closest&&e.target.closest('a[href^=""tel:""]');" & nl
                & "  if(!a||e.defaultPrevented||e.button||e.metaKey||e.ctrlKey||e.shiftKey||e.altKey)return;if(window.dpGoogleTag)dpGoogleTag();" & nl;
            if (ga) out &= "  gtag('event','click_to_call',{link_url:a.href});" & nl;
            if (len(t.call)) out &= "  e.preventDefault();var h=a.href,go=0,f=function(){if(!go){go=1;location.href=h;}};" & nl
                & "  gtag('event','conversion',{send_to:#util.js(t.call)#,event_callback:f});setTimeout(f,800);" & nl;
            out &= "  });" & nl;
        }
        return out & "</script>";
    }

    /** Tag Manager's <noscript> part, for the page's <body> (empty for gtag.js or no tag). */
    public string function googleTagNoscript() {
        var t = googleTag();
        if (!t.gtm) return "";
        return '<!-- Google Tag Manager (noscript) --><noscript><iframe src="https://www.googletagmanager.com/ns.html?id=#t.id#" height="0" width="0" style="display:none;visibility:hidden"></iframe></noscript>';
    }

    /** Everything for <head> except the theme's own: title, meta, links, Open Graph, cards, JSON-LD. */
    public string function headTags(required struct ctx) {
        var app = variables.app;
        var util = app.util;
        var o = app.options;
        var tags = [];
        var title = documentTitle(arguments.ctx);
        var desc = description(arguments.ctx);
        var canon = canonical(arguments.ctx);
        var r = arguments.ctx.route;
        var hasPost = structKeyExists(arguments.ctx, "post") && listFind("single,page,posts", r.type);

        arrayAppend(tags, "<title>#util.e(title)#</title>");
        if (len(desc)) arrayAppend(tags, '<meta name="description" content="#util.attr(desc)#">');
        if (noindex(arguments.ctx)) arrayAppend(tags, '<meta name="robots" content="noindex, follow">');
        else arrayAppend(tags, '<meta name="robots" content="index, follow, max-image-preview:large, max-snippet:-1, max-video-preview:-1">');
        if (len(canon)) arrayAppend(tags, '<link rel="canonical" href="#util.attr(canon)#">');
        if (r.type == "home" || r.type == "posts" || listFind("category,tag,author,taxonomy,typeArchive", r.type)
            || (r.type == "page" && (arguments.ctx.pagination.paged ?: false))) {
            var p = arguments.ctx.pagination;
            var base = r.type == "home" ? "/" : reReplace(reReplace(canon, "^https?://[^/]+", ""), "page/\d+/$", "");
            if (p.page > 1) arrayAppend(tags, '<link rel="prev" href="#util.attr(app.siteUrl() & app.router.paged(base, p.page - 1))#">');
            if (p.page < p.pages) arrayAppend(tags, '<link rel="next" href="#util.attr(app.siteUrl() & app.router.paged(base, p.page + 1))#">');
        }
        if (o.get("feed.enabled", true))
            arrayAppend(tags, '<link rel="alternate" type="application/rss+xml" title="#util.attr(o.get('site.title'))#" href="#util.attr(app.siteUrl() & app.router.link('/feed/'))#">');

        // Verification for search consoles and Pinterest
        var verify = { verifyGoogle: "google-site-verification", verifyBing: "msvalidate.01", verifyYandex: "yandex-verification", verifyPinterest: "p:domain_verify" };
        for (var k in verify) if (len(trim(o.get("seo." & k, "")))) arrayAppend(tags, '<meta name="#verify[k]#" content="#util.attr(trim(o.get('seo.' & k)))#">');

        // Icons
        var icon = app.media.get(val(o.get("site.iconMediaId", 0)));
        if (!isNull(local.icon) && app.media.isVector(icon)) {
            // An SVG icon stays sharp at every size; iOS home screens need a PNG, so no apple-touch-icon from it.
            arrayAppend(tags, '<link rel="icon" href="#util.attr(app.media.fileUrl(icon))#" type="image/svg+xml">');
        } else if (!isNull(local.icon)) {
            arrayAppend(tags, '<link rel="icon" href="#util.attr(app.media.fileUrl(icon, 64))#">');
            arrayAppend(tags, '<link rel="apple-touch-icon" href="#util.attr(app.media.shareUrl(icon))#">');
        }

        // Open Graph and Twitter cards
        var image = shareImage(arguments.ctx);
        var og = {
            "og:type": hasPost && arguments.ctx.post.type == "post" ? "article" : "website",
            "og:site_name": o.get("site.title"),
            "og:title": hasPost && len(trim(arguments.ctx.post.seo_title)) ? arguments.ctx.post.seo_title : (hasPost ? arguments.ctx.post.title : title),
            "og:description": desc,
            "og:url": len(canon) ? canon : app.siteUrl() & r.path,
            "og:locale": replace(o.get("site.language", "en"), "-", "_")
        };
        if (!isNull(local.image)) {
            og["og:image"] = app.siteUrl() & app.media.shareUrl(image);
            og["og:image:width"] = image.variants.fallback.w ?: image.width;
            og["og:image:height"] = image.variants.fallback.h ?: image.height;
            og["og:image:alt"] = image.alt;
        }
        if (hasPost && arguments.ctx.post.type == "post") {
            og["article:published_time"] = util.isoDate(arguments.ctx.post.published_at);
            og["article:modified_time"] = util.isoDate(arguments.ctx.post.updated_at);
        }
        og = app.hooks.applyFilters("og_tags", og, { ctx: arguments.ctx });
        for (var k in og) if (len(og[k])) arrayAppend(tags, '<meta property="#k#" content="#util.attr(og[k])#">');
        if (hasPost && arguments.ctx.post.type == "post") {
            for (var t in app.content.termsOf(arguments.ctx.post.id, "tag")) arrayAppend(tags, '<meta property="article:tag" content="#util.attr(t.name)#">');
        }
        arrayAppend(tags, '<meta name="twitter:card" content="#isNull(local.image) ? 'summary' : 'summary_large_image'#">');
        if (hasPost && arguments.ctx.post.type == "post" && arguments.ctx.post.reading_minutes > 0) {
            arrayAppend(tags, '<meta name="twitter:label1" content="Reading time">');
            arrayAppend(tags, '<meta name="twitter:data1" content="#arguments.ctx.post.reading_minutes# min">');
        }
        arrayAppend(tags, app.social.metaTags(arguments.ctx), true);

        arrayAppend(tags, '<script type="application/ld+json">' & util.js(jsonLd(arguments.ctx, title, desc, canon, isNull(local.image) ? {} : image)) & '</script>');
        tags = app.hooks.applyFilters("head_tags", tags, { ctx: arguments.ctx });
        return arrayToList(tags, chr(10));
    }

    /**
     * The post's featured image, else the first image in it, else the site's default share image. SVGs are passed over:
     * Facebook, X, LinkedIn and Google's image fields don't read them.
     */
    public any function shareImage(required struct ctx) {
        var app = variables.app;
        // app.media.get() returns null for a missing item, which leaves the variable undefined: test it with
        // isNull() where it is set, never by passing it to a function.
        var m = "";
        if (structKeyExists(arguments.ctx, "post") && listFind("single,page,posts", arguments.ctx.route.type)) {
            m = app.media.get(val(arguments.ctx.post.featured_media_id));
            if (!isNull(local.m) && !app.media.isVector(m)) return m;
            for (var hit in reMatchNoCase("data-media-id=""(\d+)""", arguments.ctx.post.content)) {
                m = app.media.get(val(reReplace(hit, "\D", "", "all")));
                if (!isNull(local.m) && !app.media.isVector(m)) return m;
            }
        }
        m = app.media.get(val(app.options.get("seo.defaultImageMediaId", 0)));
        if (!isNull(local.m) && !app.media.isVector(m)) return m;
        return javacast("null", "");
    }

    /** One @graph: WebSite (with search), the publisher, the page, the article, breadcrumbs. */
    public struct function jsonLd(required struct ctx, string title = "", string desc = "", string canon = "", struct image = {}) {
        var app = variables.app;
        var util = app.util;
        var o = app.options;
        var siteUrl = app.siteUrl();
        var graph = [];
        var publisherId = siteUrl & "/##publisher";
        var publisher = {
            "@type": o.get("seo.organizationType", "Organization") == "Person" ? "Person" : "Organization",
            "@id": publisherId,
            "name": len(o.get("seo.organizationName", "")) ? o.get("seo.organizationName") : o.get("site.title"),
            "url": siteUrl & "/"
        };
        var same = app.social.sameAs();
        if (arrayLen(same)) publisher["sameAs"] = same;
        var logo = app.media.get(val(o.get("seo.organizationLogoMediaId", 0)));
        if (isNull(local.logo) || app.media.isVector(logo)) logo = app.media.get(val(o.get("site.logoMediaId", 0)));
        // Google wants a raster logo (PNG, JPEG, WebP): an SVG one is left out of the structured data.
        if (!isNull(local.logo) && !app.media.isVector(logo)) publisher[publisher["@type"] == "Person" ? "image" : "logo"] = { "@type": "ImageObject", "url": siteUrl & app.media.shareUrl(logo), "width": logo.width, "height": logo.height };
        arrayAppend(graph, publisher);
        arrayAppend(graph, {
            "@type": "WebSite", "@id": siteUrl & "/##website", "url": siteUrl & "/", "name": o.get("site.title"),
            "description": o.get("site.tagline"), "publisher": { "@id": publisherId }, "inLanguage": o.get("site.language", "en"),
            "potentialAction": { "@type": "SearchAction", "target": { "@type": "EntryPoint", "urlTemplate": siteUrl & app.router.searchUrl("") & "{search_term_string}" }, "query-input": "required name=search_term_string" }
        });
        var r = arguments.ctx.route;
        if (len(arguments.canon)) {
            var page = { "@type": r.type == "search" ? "SearchResultsPage" : (listFind("category,tag,author,home,posts", r.type) ? "CollectionPage" : "WebPage"),
                "@id": arguments.canon & "##webpage", "url": arguments.canon, "name": arguments.title, "isPartOf": { "@id": siteUrl & "/##website" },
                "inLanguage": o.get("site.language", "en") };
            if (len(arguments.desc)) page["description"] = arguments.desc;
            if (!structIsEmpty(arguments.image)) page["primaryImageOfPage"] = { "@type": "ImageObject", "url": siteUrl & app.media.shareUrl(arguments.image) };
            if (o.get("seo.breadcrumbs", true) && r.type != "home") page["breadcrumb"] = { "@id": arguments.canon & "##breadcrumb" };
            arrayAppend(graph, page);

            if (structKeyExists(arguments.ctx, "post") && r.type == "single") {
                var p = arguments.ctx.post;
                var author = app.users.get(val(p.author_id));
                var article = {
                    "@type": "BlogPosting", "@id": arguments.canon & "##article", "headline": left(p.title, 110),
                    "mainEntityOfPage": { "@id": arguments.canon & "##webpage" }, "isPartOf": { "@id": arguments.canon & "##webpage" },
                    "datePublished": util.isoDate(p.published_at), "dateModified": util.isoDate(p.updated_at),
                    "wordCount": p.word_count, "publisher": { "@id": publisherId }, "inLanguage": o.get("site.language", "en")
                };
                if (len(arguments.desc)) article["description"] = arguments.desc;
                if (!isNull(local.author)) article["author"] = { "@type": "Person", "name": author.name, "url": siteUrl & app.router.authorUrl(author) };
                if (p.reading_minutes > 0) article["timeRequired"] = "PT#p.reading_minutes#M";
                if (len(p.reading_level)) article["educationalLevel"] = p.reading_level;
                if (!structIsEmpty(arguments.image)) article["image"] = { "@type": "ImageObject", "url": siteUrl & app.media.shareUrl(arguments.image), "width": arguments.image.width, "height": arguments.image.height };
                var keywords = arrayMap(app.content.termsOf(p.id, "tag"), function(t) { return t.name; });
                if (arrayLen(keywords)) article["keywords"] = arrayToList(keywords, ", ");
                var sections = arrayMap(app.content.termsOf(p.id, "category"), function(t) { return t.name; });
                if (arrayLen(sections)) article["articleSection"] = sections;
                arrayAppend(graph, article);
            }
            // Accordions of the page builder marked as FAQ.
            if (isStruct(arguments.ctx.post ?: "") && len(arguments.ctx.post.blocks ?: "")) {
                var questions = arrayMap(app.blocks.faq(arguments.ctx.post.blocks), function(q) {
                    return { "@type": "Question", "name": q.question, "acceptedAnswer": { "@type": "Answer", "text": q.answer } };
                });
                if (arrayLen(questions)) arrayAppend(graph, { "@type": "FAQPage", "@id": arguments.canon & "##faq", "mainEntity": questions });
            }
            // Testimonials shown on the page: each service they're about, and the reviews themselves. A service's own page
            // carries that service and its reviews. Google reads reviews only on a few types (Organization yes, Service
            // no), so the reviews and the overall rating sit on the business, which the services name as provider.
            var rv = isStruct(arguments.ctx.post ?: "") && (r.type ?: "") == "page" ? serviceReviews(publisherId, arguments.ctx.post.id) : { services: [], reviews: [] };
            if (!arrayLen(rv.services) && showsTestimonials(arguments.ctx)) rv = serviceReviews(publisherId);
            for (var service in rv.services) arrayAppend(graph, service);
            if (arrayLen(rv.reviews) && graph[1]["@type"] == "Organization") {
                graph[1]["review"] = rv.reviews;
                graph[1]["aggregateRating"] = rv.rating;
            }
            if (o.get("seo.breadcrumbs", true) && r.type != "home") {
                var items = [{ "@type": "ListItem", "position": 1, "name": "Home", "item": siteUrl & "/" }];
                for (var crumb in breadcrumbs(arguments.ctx)) arrayAppend(items, { "@type": "ListItem", "position": arrayLen(items) + 1, "name": crumb.name, "item": siteUrl & crumb.url });
                // Named after the page it leads to, so Search Console lists it by name instead of "Unnamed item".
                arrayAppend(graph, { "@type": "BreadcrumbList", "@id": arguments.canon & "##breadcrumb", "name": items[arrayLen(items)].name, "itemListElement": items });
            }
        }
        return { "@context": "https://schema.org", "@graph": graph };
    }

    /**
     * Whether the page lists testimonials: its text or layout holds [testimonials], or the theme says so (the
     * shows_testimonials filter, for a template that lists them itself).
     */
    public boolean function showsTestimonials(required struct ctx) {
        var p = arguments.ctx.post ?: "";
        if (!isStruct(p) || !listFind("page,single", arguments.ctx.route.type ?: "")) return false;
        var own = findNoCase("[testimonials", p.content ?: "") > 0 || findNoCase('"testimonials"', p.blocks ?: "") > 0;
        return variables.app.hooks.applyFilters("shows_testimonials", own, { ctx: arguments.ctx }) == true;
    }

    /**
     * The service pages the published testimonials are about (those with a rating and a service), as schema.org
     * Service nodes, and the testimonials as Reviews (each once, however many services it names). A review is by the
     * client the testimonial is titled with ("Anonymous" when untitled), dated when it was published. rating averages
     * every rated testimonial on the site. With serviceId, only that service and its reviews.
     * Returns {services, reviews, rating}.
     */
    public struct function serviceReviews(required string publisherId, numeric serviceId = 0) {
        var app = variables.app;
        var util = app.util;
        var siteUrl = app.siteUrl();
        var byService = [:];
        var reviews = [];
        var total = 0;
        var count = 0;
        for (var t in app.content.listPosts({ type: "testimonial", status: "published", perPage: 500 }).items) {
            var m = app.content.meta(t);
            var stars = min(5, val(m.rating ?: 0));
            if (stars < 1) continue;
            total += stars;
            count++;
            var listed = false;
            // A testimonial about several services is about each of them.
            for (var key in app.content.serviceIds(t)) {
                if (arguments.serviceId > 0 && key != arguments.serviceId) continue;
                if (!structKeyExists(byService, key)) {
                    var page = app.content.getPost(key);
                    if (isNull(local.page) || page.status != "published") continue;
                    var address = siteUrl & app.router.postUrl(page);
                    byService[key] = { "@type": "Service", "@id": address & "##service", "name": page.title, "serviceType": page.title,
                        "url": address, "provider": { "@id": arguments.publisherId } };
                }
                if (listed) continue;
                listed = true;
                // The testimonial's title is the client's name, as the quote cards show it.
                var who = trim(util.stripHtml(t.title));
                arrayAppend(reviews, { "@type": "Review", "author": { "@type": "Person", "name": len(who) ? who : "Anonymous" },
                    "datePublished": dateFormat(util.parseDbDate(t.published_at), "yyyy-mm-dd"),
                    "reviewBody": trim(util.stripHtml(t.content)),
                    "reviewRating": { "@type": "Rating", "ratingValue": stars, "bestRating": 5, "worstRating": 1 } });
            }
        }
        var out = [];
        for (var k in byService) arrayAppend(out, byService[k]);
        return { services: out, reviews: reviews,
            rating: count ? { "@type": "AggregateRating", "ratingValue": round(total / count * 10) / 10, "reviewCount": count, "bestRating": 5, "worstRating": 1 } : {} };
    }

    /** The trail to a page after Home: [{name, url}]. */
    public array function breadcrumbs(required struct ctx) {
        var app = variables.app;
        var out = [];
        var r = arguments.ctx.route;
        switch (r.type) {
            case "single":
                var firstTax = app.types.get(arguments.ctx.post.type).taxonomies;
                var cats = arrayLen(firstTax) ? app.content.termsOf(arguments.ctx.post.id, firstTax[1]) : [];
                if (arrayLen(cats)) arrayAppend(out, { name: cats[1].name, url: app.router.termUrl(cats[1]) });
                arrayAppend(out, { name: arguments.ctx.post.title, url: app.router.postUrl(arguments.ctx.post) });
                break;
            case "page": case "posts":
                var chain = [];
                var p = arguments.ctx.post;
                for (var guard = 0; !isNull(local.p) && guard < 10; guard++) {
                    arrayPrepend(chain, { name: p.title, url: app.router.postUrl(p) });
                    p = val(p.parent_id) > 0 ? app.content.getPost(p.parent_id) : javacast("null", "");
                }
                out = chain;
                break;
            case "category": case "tag": case "taxonomy":
                // The term under its parents.
                var trail = [];
                var tt = arguments.ctx.term;
                for (var g = 0; !isNull(local.tt) && g < 6; g++) {
                    arrayPrepend(trail, { name: tt.name, url: app.router.termUrl(tt) });
                    tt = val(tt.parent_id) > 0 ? app.content.getTermById(tt.parent_id) : javacast("null", "");
                }
                out = trail;
                break;
            case "typeArchive":
                arrayAppend(out, { name: app.types.get(r.postType).label, url: "/" & app.types.get(r.postType).base & "/" });
                break;
            case "author":
                arrayAppend(out, { name: arguments.ctx.author.name, url: app.router.authorUrl(arguments.ctx.author) });
                break;
            case "search":
                arrayAppend(out, { name: "Search", url: app.router.searchUrl(arguments.ctx.query) });
                break;
        }
        return out;
    }

    // ---------------------------------------------------------------- robots.txt, llms.txt

    /**
     * The Link response header (RFC 8288) every page sends, so agents can find the site's machine-readable resources
     * without reading the HTML: the API catalog (RFC 9727) when the site has one, the sitemap, the feed and llms.txt.
     */
    public string function linkHeader() {
        var app = variables.app;
        var o = app.options;
        var links = [];
        if (fileExists(expandPath("/.well-known/api-catalog"))) arrayAppend(links, '</.well-known/api-catalog>; rel="api-catalog"');
        if (o.get("sitemap.enabled", true)) arrayAppend(links, '<#app.router.link("/sitemap.xml")#>; rel="sitemap"; type="application/xml"');
        if (o.get("feed.enabled", true)) arrayAppend(links, '<#app.router.link("/feed/")#>; rel="alternate"; type="application/rss+xml"');
        if (o.get("robots.llmsTxt", true)) arrayAppend(links, '<#app.router.link("/llms.txt")#>; rel="describedby"; type="text/plain"');
        return arrayToList(links, ", ");
    }

    public string function robotsTxt() {
        var app = variables.app;
        var o = app.options;
        var text = replace(o.get("robots.text", ""), chr(13), "", "all");
        if (o.get("robots.blockAiCrawlers", false)) {
            text &= chr(10);
            for (var bot in app.util.splitList(o.get("robots.aiCrawlers", ""))) text &= "User-agent: " & bot & chr(10) & "Disallow: /" & chr(10) & chr(10);
        }
        if (o.get("robots.addSitemap", true) && o.get("sitemap.enabled", true)) text = trim(text) & chr(10) & chr(10) & "Sitemap: " & app.siteUrl() & app.router.link("/sitemap.xml") & chr(10);
        return app.hooks.applyFilters("robots_txt", text);
    }

    /** llms.txt (llmstxt.org): what the site is and its main pages, in Markdown, for language models. */
    public string function llmsTxt() {
        var app = variables.app;
        var o = app.options;
        var nl = chr(10);
        var out = "## " & o.get("site.title") & nl & nl & "> " & o.get("site.tagline") & nl & nl;
        var pages = app.content.listPosts({ type: "page", perPage: 50 }).items;
        if (arrayLen(pages)) {
            out &= "#### Pages" & nl & nl;
            for (var p in pages) if (p.noindex != 1) out &= "- [" & p.title & "](" & app.siteUrl() & app.router.postUrl(p) & "): " & app.util.truncateChars(app.content.excerptOf(p, 30), 140) & nl;
            out &= nl;
        }
        var posts = app.content.listPosts({ type: "post", perPage: 50 }).items;
        if (arrayLen(posts)) {
            out &= "#### Articles" & nl & nl;
            for (var p in posts) if (p.noindex != 1) out &= "- [" & p.title & "](" & app.siteUrl() & app.router.postUrl(p) & "): " & app.util.truncateChars(app.content.excerptOf(p, 30), 140) & nl;
        }
        return app.hooks.applyFilters("llms_txt", out);
    }

    // ---------------------------------------------------------------- sitemaps

    public string function sitemapIndex() {
        var app = variables.app;
        var o = app.options;
        var nl = chr(10);
        var xml = '<?xml version="1.0" encoding="UTF-8"?>' & nl & '<sitemapindex xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">' & nl;
        for (var part in parts()) {
            if (!o.get("sitemap." & part, true)) continue;
            var info = partInfo(part);
            for (var n = 1; n <= info.files; n++) {
                xml &= "  <sitemap><loc>" & app.util.xml(app.siteUrl() & app.router.link("/sitemap-" & part & (n > 1 ? "-" & n : "") & ".xml")) & "</loc>"
                    & (len(info.lastmod) ? "<lastmod>" & app.util.isoDate(info.lastmod) & "</lastmod>" : "") & "</sitemap>" & nl;
            }
        }
        return xml & "</sitemapindex>" & nl;
    }

    /** One sitemap file (1,000 addresses each); "" when there is no such file. */
    public string function sitemapPart(required string part, numeric page = 1) {
        var app = variables.app;
        var o = app.options;
        if (!o.get("sitemap." & arguments.part, true)) return "";
        var info = partInfo(arguments.part);
        if (arguments.page < 1 || arguments.page > info.files) return "";
        var nl = chr(10);
        var images = o.get("sitemap.images", true);
        var xml = '<?xml version="1.0" encoding="UTF-8"?>' & nl
            & '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9"' & (images ? ' xmlns:image="http://www.google.com/schemas/sitemap-image/1.1"' : '') & '>' & nl;
        var entries = [];
        if (!arrayFindNoCase(parts(), arguments.part)) return "";
        var typeKey = partType(arguments.part);
        if (len(typeKey)) {
            var list = app.content.listPosts({ type: typeKey, perPage: 1000, page: arguments.page, order: "p.published_at DESC" }).items;
            for (var p in list) {
                if (p.noindex == 1 || len(trim(p.canonical))) continue;
                var e = { loc: app.siteUrl() & app.router.postUrl(p), lastmod: len(p.updated_at) ? p.updated_at : p.published_at, images: [] };
                // A page that lists things (the front page, the blog, the portfolio) changed when what it lists did.
                var role = sitemapRole(p);
                if (len(role.lists)) {
                    var newest = app.db.scalar("SELECT MAX(COALESCE(NULLIF(updated_at, ''), published_at)) AS lastmod FROM {posts} WHERE type IN (:types)"
                        & " AND status = 'published' AND published_at <= :now", { types: { value: role.lists, list: true }, now: app.util.dbDate() }, "");
                    if (len(newest ?: "") && newest > e.lastmod) e.lastmod = newest;
                }
                e.priority = role.priority;
                e.changefreq = changeFreq(e.lastmod, len(role.lists) > 0);
                if (images) {
                    var ids = [];
                    if (val(p.featured_media_id)) arrayAppend(ids, val(p.featured_media_id));
                    for (var mm in reMatchNoCase("data-media-id=""(\d+)""", p.content)) arrayAppend(ids, val(reReplace(mm, "\D", "", "all")));
                    for (var id in ids) {
                        var m = app.media.get(id);
                        if (!isNull(local.m)) arrayAppend(e.images, app.siteUrl() & app.media.fileUrl(m));
                    }
                }
                arrayAppend(entries, e);
            }
        } else {
            var taxKey = arguments.part == "categories" ? "category" : (arguments.part == "tags" ? "tag" : arguments.part);
            var termPriority = taxKey == "tag" || reFindNoCase("tag$", taxKey) ? 0.4 : 0.5;
            for (var t in app.content.listTerms(taxKey, true)) {
                if (t.post_count <= 0) continue;
                var tLast = termLastmod(t);
                arrayAppend(entries, { loc: app.siteUrl() & app.router.termUrl(t), lastmod: tLast, images: [],
                    priority: termPriority, changefreq: changeFreq(tLast, false) });
            }
        }
        entries = app.hooks.applyFilters("sitemap_entries", entries, { part: arguments.part });
        for (var e in entries) {
            var em = len(e.lastmod ?: "") ? app.util.isoDate(e.lastmod) : "";
            xml &= "  <url><loc>" & app.util.xml(e.loc) & "</loc>" & (len(em) ? "<lastmod>" & em & "</lastmod>" : "")
                & (len(e.changefreq ?: "") ? "<changefreq>" & e.changefreq & "</changefreq>" : "")
                & (isNumeric(e.priority ?: "") ? "<priority>" & numberFormat(e.priority, "0.0") & "</priority>" : "");
            for (var img in e.images) xml &= "<image:image><image:loc>" & app.util.xml(img) & "</image:loc></image:image>";
            xml &= "</url>" & nl;
        }
        return xml & "</urlset>" & nl;
    }

    /** The sitemap files: posts, pages, categories, tags, then each other public type and taxonomy by its key. */
    public array function parts() {
        var out = ["posts", "pages", "categories", "tags"];
        for (var t in variables.app.types.custom()) if (t.public) arrayAppend(out, t.key);
        for (var x in variables.app.types.taxonomyList()) if (x.public && !listFind("category,tag", x.key)) arrayAppend(out, x.key);
        return out;
    }

    /** The content type a sitemap file lists, or "" for a taxonomy's. */
    private string function partType(required string part) {
        if (arguments.part == "posts") return "post";
        if (arguments.part == "pages") return "page";
        return variables.app.types.exists(arguments.part) && !variables.app.types.taxonomyExists(arguments.part) ? arguments.part : "";
    }

    /**
     * How many files a part takes (1,000 addresses each) and when it last changed. A part with nothing to list takes
     * no file: it is left out of the index and its address is not found (an empty urlset helps no one).
     */
    private struct function partInfo(required string part) {
        var app = variables.app;
        if (len(partType(arguments.part))) {
            // sitemapPart pages through everything published (1,000 a file) and skips what is not indexed or points
            // elsewhere: files counted from the first, and none when the second leaves nothing.
            var params = { type: partType(arguments.part), now: app.util.dbDate() };
            var published = "FROM {posts} WHERE type = :type AND status = 'published' AND published_at <= :now";
            var listed = published & " AND noindex = 0 AND TRIM(COALESCE(canonical, '')) = ''";
            if (!val(app.db.scalar("SELECT COUNT(*) " & listed, params, 0))) return { files: 0, lastmod: "" };
            var n = val(app.db.scalar("SELECT COUNT(*) " & published, params, 0));
            var last = app.db.scalar("SELECT MAX(updated_at) " & listed, params, "");
            // The pages' file lists the front page, the blog and the portfolio, which change with what they list.
            if (params.type == "page") {
                var newest = app.db.scalar("SELECT MAX(COALESCE(NULLIF(updated_at, ''), published_at)) AS lastmod FROM {posts} WHERE type IN ('post','portfolio','testimonial')"
                    & " AND status = 'published' AND published_at <= :now", { now: params.now }, "");
                if (len(newest ?: "") && newest > (last ?: "")) last = newest;
            }
            return { files: ceiling(n / 1000), lastmod: last };
        }
        var taxKey = arguments.part == "categories" ? "category" : (arguments.part == "tags" ? "tag" : arguments.part);
        var used = arrayFilter(app.content.listTerms(taxKey, true), function(t) { return t.post_count > 0; });
        var last = "";
        for (var u in used) {
            var ul = termLastmod(u);
            if (len(ul) && (!len(last) || ul > last)) last = ul;
        }
        return { files: arrayLen(used) ? 1 : 0, lastmod: last };
    }

    /** When a term's listing last changed: the newest change to what it lists (its own posts and those under it). */
    private string function termLastmod(required struct term) {
        var app = variables.app;
        // Asked for by the index and by the file in the same request: worked out once.
        request.dpTermLastmods = request.dpTermLastmods ?: {};
        if (structKeyExists(request.dpTermLastmods, arguments.term.id)) return request.dpTermLastmods[arguments.term.id];
        var ids = app.content.withChildren(arguments.term.id);
        var last = app.db.scalar("SELECT MAX(COALESCE(NULLIF(p.updated_at, ''), p.published_at)) AS lastmod FROM {posts} p JOIN {post_terms} pt ON pt.post_id = p.id"
            & " WHERE pt.term_id IN (:ids) AND p.status = 'published' AND p.published_at <= :now",
            { ids: { value: arrayToList(ids), list: true, cfsqltype: "integer" }, now: app.util.dbDate() }, "");
        request.dpTermLastmods[arguments.term.id] = last ?: "";
        return request.dpTermLastmods[arguments.term.id];
    }

    /**
     * An address's place in the sitemap: priority (0.0 to 1.0: the front page most, then the listing pages and
     * top-level pages such as the services, projects, articles, then pages under others) and lists (the types a page
     * lists, so its last change is theirs).
     */
    private struct function sitemapRole(required struct post) {
        var app = variables.app;
        var p = arguments.post;
        if (p.type == "post") return { priority: 0.6, lists: "" };
        if (p.type != "page") return { priority: 0.7, lists: "" };
        if (app.router.postUrl(p) == app.router.link("/")) return { priority: 1.0, lists: "post,portfolio,testimonial" };
        var listings = { blogPage: "post,portfolio", portfolioPage: "portfolio", testimonialsPage: "testimonial" };
        for (var k in listings) if (val(app.themes.setting(k) ?: 0) == p.id) return { priority: 0.8, lists: listings[k] };
        return { priority: val(p.parent_id ?: 0) ? 0.6 : 0.8, lists: "" };
    }

    /**
     * How often an address is worth fetching again, from how recently it changed: what changed lately is likely to
     * change again; what has stood for a year rarely does. Listings (often) change whenever something new appears.
     */
    private string function changeFreq(string lastmod = "", boolean listing = false) {
        var d = variables.app.util.parseDbDate(arguments.lastmod);
        if (!isDate(d)) return arguments.listing ? "weekly" : "monthly";
        var days = dateDiff("d", d, now());
        if (days <= 7) return arguments.listing ? "daily" : "weekly";
        if (days <= 90) return arguments.listing ? "weekly" : "monthly";
        if (days <= 365) return "monthly";
        return "yearly";
    }

    // ---------------------------------------------------------------- feed

    public string function rss() {
        var app = variables.app;
        var o = app.options;
        var util = app.util;
        var nl = chr(10);
        var items = app.content.listPosts({ type: "post", perPage: val(o.get("feed.items", 20)) }).items;
        var xml = '<?xml version="1.0" encoding="UTF-8"?>' & nl
            & '<rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom" xmlns:content="http://purl.org/rss/1.0/modules/content/" xmlns:dc="http://purl.org/dc/elements/1.1/">' & nl
            & '<channel><title>' & util.xml(o.get("site.title")) & '</title><link>' & util.xml(app.siteUrl() & "/") & '</link>'
            & '<description>' & util.xml(o.get("site.tagline")) & '</description><language>' & util.xml(o.get("site.language", "en")) & '</language>'
            & '<atom:link href="' & util.xml(app.siteUrl() & app.router.link("/feed/")) & '" rel="self" type="application/rss+xml"/>' & nl;
        if (arrayLen(items)) xml &= '<lastBuildDate>' & util.rfcDate(items[1].updated_at) & '</lastBuildDate>' & nl;
        for (var p in items) {
            var link = app.siteUrl() & app.router.postUrl(p);
            var author = app.users.get(val(p.author_id));
            xml &= '<item><title>' & util.xml(p.title) & '</title><link>' & util.xml(link) & '</link><guid isPermaLink="false">' & util.xml(app.siteUrl() & "/?p=" & p.id) & '</guid>'
                & '<pubDate>' & util.rfcDate(p.published_at) & '</pubDate>'
                & (isNull(local.author) ? '' : '<dc:creator>' & util.xml(author.name) & '</dc:creator>')
                & '<description>' & util.xml(app.content.excerptOf(p, 55)) & '</description>';
            for (var c in app.content.termsOf(p.id, "category")) xml &= '<category>' & util.xml(c.name) & '</category>';
            if (o.get("feed.fullText", false)) xml &= '<content:encoded><![CDATA[' & replace(absoluteLinks(app.content.render(p)), "]]>", "]]]]><![CDATA[>", "all") & ']]></content:encoded>';
            xml &= '</item>' & nl;
        }
        return xml & '</channel></rss>' & nl;
    }

    private string function absoluteLinks(required string html) {
        var base = variables.app.siteUrl();
        return reReplace(arguments.html, "(href|src|srcset)=""/(?!/)", "\1=""" & base & "/", "all");
    }

    // ---------------------------------------------------------------- the editor's checks

    /**
     * Checks a draft the way search engines judge pages: [{id, status: good|ok|bad, message}]. input: title, slug,
     * content, seo_title, seo_description, focus_keyword, featured_media_id.
     */
    public array function analyze(required struct input) {
        var app = variables.app;
        var util = app.util;
        var out = [];
        var add = function(id, status, message) { arrayAppend(out, { id: id, status: status, message: message }); };
        var title = trim(len(trim(arguments.input.seo_title ?: "")) ? arguments.input.seo_title : (arguments.input.title ?: ""));
        var desc = trim(arguments.input.seo_description ?: "");
        var html = arguments.input.content ?: "";
        var text = util.stripHtml(reReplace(html, "\[[^\]]+\]", " ", "all"));
        var words = util.wordCount(text);
        var keyword = lCase(trim(arguments.input.focus_keyword ?: ""));
        var slug = arguments.input.slug ?: "";

        var tl = len(title);
        if (tl == 0) add("title", "bad", "There is no title.");
        else if (tl < 30) add("title", "ok", "The search title is short (#tl# characters); 30 to 60 shows best.");
        else if (tl > 60) add("title", "ok", "The search title is #tl# characters; past about 60 it is cut off in results.");
        else add("title", "good", "The search title is a good length (#tl# characters).");

        var dl = len(desc);
        if (dl == 0) add("description", "ok", "No meta description: search engines will pick text from the page. Write one of 120–155 characters.");
        else if (dl < 70) add("description", "ok", "The meta description is short (#dl# characters).");
        else if (dl > 160) add("description", "ok", "The meta description is #dl# characters; past about 160 it is cut off.");
        else add("description", "good", "The meta description is a good length.");

        if (words < 300) add("length", words < 150 ? "bad" : "ok", "#words# words. Pages under 300 words rarely rank for anything competitive.");
        else add("length", "good", "#words# words.");

        if (reFindNoCase("<h1\b", html)) add("h1", "bad", "The content has an H1; the title already is the page's H1. Use H2 and H3 for sections.");
        var h2 = arrayLen(reMatchNoCase("<h2\b", html));
        if (words > 400 && h2 == 0) add("headings", "ok", "No H2 sections: headings help readers scan and search engines understand the parts.");
        else if (h2 > 0) add("headings", "good", "#h2# section heading#h2 == 1 ? '' : 's'#.");

        var imgs = reMatchNoCase("<img\b[^>]*>", html);
        var noAlt = 0;
        for (var i in imgs) if (!reFindNoCase("\balt=""[^""]+""", i)) noAlt++;
        if (noAlt) add("alt", "bad", "#noAlt# image#noAlt == 1 ? ' has' : 's have'# no alternative text.");
        else if (arrayLen(imgs)) add("alt", "good", "Every image has alternative text.");
        if (val(arguments.input.featured_media_id ?: 0) == 0) add("image", "ok", "No featured image: shares on social networks will have no picture (or the site's default).");

        var links = reMatchNoCase("<a\b[^>]*href=""[^""]+""", html);
        var internal = 0;
        var external = 0;
        for (var l in links) {
            if (reFindNoCase("href=""(https?:)?//", l) && !findNoCase(reReplace(app.siteUrl(), "^https?:", ""), l)) external++;
            else internal++;
        }
        if (internal == 0 && words > 300) add("internal", "ok", "No links to other pages of the site.");
        else if (internal > 0) add("internal", "good", "#internal# link#internal == 1 ? '' : 's'# to the site's own pages.");
        if (external > 0) add("external", "good", "#external# link#external == 1 ? '' : 's'# to other sites.");

        if (len(slug) > 75) add("slug", "ok", "The address is long; shorter ones are easier to share.");

        if (len(keyword)) {
            var kwSlug = util.slugify(keyword);
            add("kw-title", findNoCase(keyword, title) ? "good" : "bad", findNoCase(keyword, title) ? "The focus keyword is in the title." : "The focus keyword is not in the title.");
            add("kw-desc", len(desc) && findNoCase(keyword, desc) ? "good" : "ok", findNoCase(keyword, desc) ? "The focus keyword is in the meta description." : "The meta description does not mention the focus keyword.");
            add("kw-slug", find(kwSlug, slug) ? "good" : "ok", find(kwSlug, slug) ? "The focus keyword is in the address." : "The address does not contain the focus keyword.");
            var firstPara = util.truncateWords(text, 80, "");
            add("kw-intro", findNoCase(keyword, firstPara) ? "good" : "ok", findNoCase(keyword, firstPara) ? "The focus keyword appears early." : "The focus keyword does not appear in the first paragraph.");
            var hits = arrayLen(reMatchNoCase("\b" & reEscape(keyword) & "\b", text));
            var density = words ? hits * listLen(keyword, " ") / words * 100 : 0;
            if (hits == 0) add("kw-density", "bad", "The focus keyword is not used in the text.");
            else if (density > 3) add("kw-density", "ok", "The focus keyword makes up #numberFormat(density, '0.0')#% of the text; it reads as stuffed above about 2.5%.");
            else add("kw-density", "good", "The focus keyword is used #hits# time#hits == 1 ? '' : 's'# (#numberFormat(density, '0.0')#%).");
        } else {
            add("keyword", "ok", "Set a focus keyword to check how well the page targets it.");
        }

        var m = app.readability.measure(html);
        if (words > 0) {
            if (m.ease < 30) add("readability", "ok", "Hard to read (reading ease #m.ease#): shorter sentences and plainer words help most readers.");
            else add("readability", "good", "Reading ease #m.ease#, grade #m.grade# (#m.level#).");
            if (m.averageSentence > 25) add("sentences", "ok", "Sentences average #m.averageSentence# words; around 20 or fewer is easier.");
        }
        return app.hooks.applyFilters("seo_analysis", out, { input: arguments.input });
    }

    private string function reEscape(required string s) {
        return reReplace(arguments.s, "([\\.^$|?*+()\[\]{}])", "\\\1", "all");
    }

}
