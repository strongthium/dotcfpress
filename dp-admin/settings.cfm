<cfinclude template="_boot.cfm">
<cfscript>
ui.require("settings");
nav = "settings";
tabs = [
    { id: "general", label: "General" }, { id: "writing", label: "Writing" }, { id: "seo", label: "SEO" }, { id: "social", label: "Social" },
    { id: "robots", label: "Robots & sitemaps" }, { id: "media", label: "Media" }, { id: "ai", label: "AI" }, { id: "mail", label: "Mail" },
    { id: "redirects", label: "Redirects" }, { id: "code", label: "Code" }
];
tab = url.tab ?: (form.tab ?: "general");
if (!arrayLen(arrayFilter(tabs, function(t) { return t.id == tab; }))) tab = "general";
pageTitle = "Settings";
o = app.options;
errors = [];

function bool(name) { return listFind(form[arguments.name] ?: "", "true") > 0; }
function num(name, fallback, minimum = 0) { var v = form[arguments.name] ?: ""; return isNumeric(v) ? max(arguments.minimum, v) : arguments.fallback; }

if (cgi.request_method == "POST") {
    try {
        switch (tab) {
            case "general":
                siteUrl = trim(form.siteUrl ?: "");
                if (len(siteUrl) && !reFindNoCase("^https?://[^/\s]+$", reReplace(siteUrl, "/+$", ""))) throw(type = "DotCFPress.Invalid", message = "The site address is a scheme and host only, like https://example.com");
                o.update("site", {
                    title: trim(form.title ?: ""), tagline: trim(form.tagline ?: ""), url: reReplace(siteUrl, "/+$", ""), language: trim(form.language ?: "en"),
                    dateFormat: form.dateFormat ?: "mmmm d, yyyy", homepage: (form.homepage ?: "posts") == "page" ? "page" : "posts",
                    homepagePageId: val(form.homepagePageId ?: 0), postsPageId: val(form.postsPageId ?: 0), postsPerPage: num("postsPerPage", 10, 1),
                    permalinks: listFind("/%postname%/,/%year%/%monthnum%/%postname%/,/blog/%postname%/,/%category%/%postname%/", form.permalinks ?: "") ? form.permalinks : "/%postname%/",
                    prettyLinks: listFind("auto,on,off", form.prettyLinks ?: "") ? form.prettyLinks : "auto",
                    logoMediaId: val(form.logoMediaId ?: 0), iconMediaId: val(form.iconMediaId ?: 0)
                });
                break;
            case "writing":
                o.update("content", { analysis: (form.analysis ?: "internal") == "ai" ? "ai" : "internal", autoAnalyze: bool("autoAnalyze"), wordsPerMinute: num("wordsPerMinute", 238, 100),
                    seoTarget: min(100, num("seoTarget", 70, 1)), maxGrade: min(20, num("maxGrade", 10, 1)) });
                o.update("feed", { enabled: bool("feedEnabled"), items: num("feedItems", 20, 1), fullText: bool("feedFullText") });
                break;
            case "seo":
                o.update("seo", {
                    titleTemplate: form.titleTemplate ?: "{title} {sep} {site}", homeTitle: form.homeTitle ?: "{site} {sep} {tagline}", separator: left(trim(form.separator ?: "–"), 3),
                    homeDescription: trim(form.homeDescription ?: ""), noindexArchives: bool("noindexArchives"), noindexAuthors: bool("noindexAuthors"), noindexSearch: bool("noindexSearch"),
                    organizationType: (form.organizationType ?: "") == "Person" ? "Person" : "Organization", organizationName: trim(form.organizationName ?: ""),
                    organizationLogoMediaId: val(form.organizationLogoMediaId ?: 0), defaultImageMediaId: val(form.defaultImageMediaId ?: 0),
                    verifyGoogle: trim(form.verifyGoogle ?: ""), verifyBing: trim(form.verifyBing ?: ""), verifyYandex: trim(form.verifyYandex ?: ""), verifyPinterest: trim(form.verifyPinterest ?: ""),
                    breadcrumbs: bool("breadcrumbs"), autoRedirects: bool("autoRedirects")
                });
                break;
            case "social":
                profiles = [];
                for (n in app.social.networks()) {
                    u = trim(form["profile_" & n.id] ?: "");
                    if (len(u) && !reFindNoCase("^https://", u)) throw(type = "DotCFPress.Invalid", message = "The #n.label# address must start with https://");
                    if (len(u)) arrayAppend(profiles, { network: n.id, url: u });
                }
                share = app.util.splitList(form.share ?: "");
                o.update("social", { profiles: profiles, share: share, xHandle: trim(form.xHandle ?: ""), facebookAppId: trim(form.facebookAppId ?: "") });
                break;
            case "robots":
                o.update("robots", { text: form.robotsText ?: "", addSitemap: bool("addSitemap"), blockAiCrawlers: bool("blockAiCrawlers"), aiCrawlers: form.aiCrawlers ?: "", llmsTxt: bool("llmsTxt") });
                o.update("sitemap", { enabled: bool("sitemapEnabled"), posts: bool("smPosts"), pages: bool("smPages"), categories: bool("smCategories"), tags: bool("smTags"), images: bool("smImages") });
                break;
            case "media":
                widths = [];
                for (w in app.util.splitList(form.widths ?: "")) if (isNumeric(w) && w >= 120 && w <= 4096) arrayAppend(widths, int(w));
                arraySort(widths, "numeric");
                o.update("media", { widths: widths, maxWidth: num("maxWidth", 2560, 320), quality: min(100, num("quality", 80, 30)),
                    fallbackFormat: listFind("auto,jpg,png", form.fallbackFormat ?: "") ? form.fallbackFormat : "auto",
                    keepOriginal: bool("keepOriginal"), autoDescribe: bool("autoDescribe"), maxUploadMb: num("maxUploadMb", 20, 1) });
                break;
            case "ai":
                current = o.get("ai", {});
                key = trim(form.apiKey ?: "");
                provider = listFind("none,anthropic,openai,compatible", form.provider ?: "") ? form.provider : "none";
                // Claude's models come from drop-downs (the Models API list); other providers' are typed.
                claude = provider == "anthropic";
                o.update("ai", { provider: provider,
                    apiKey: len(key) ? key : (bool("clearKey") ? "" : (current.apiKey ?: "")),
                    baseUrl: trim(form.baseUrl ?: ""),
                    model: trim(claude ? (form.claudeModel ?: "") : (form.model ?: "")),
                    visionModel: trim(claude ? (form.claudeVisionModel ?: "") : (form.visionModel ?: "")),
                    effort: listFind("low,medium,high,xhigh,max", form.effort ?: "") ? form.effort : "medium", timeoutSeconds: num("timeoutSeconds", 180, 30) });
                // A new key (or none listed yet): load its models now, so the drop-downs are ready.
                if (claude && (len(key) || !arrayLen(app.llm.anthropicModels())) && len(o.get("ai.apiKey", ""))) {
                    try { app.llm.fetchAnthropicModels(); } catch (any e) { arrayAppend(errors, "Saved, but the model list couldn't be loaded: " & e.message); }
                }
                break;
            case "mail":
                if (len(trim(form.mailFrom ?: "")) && !isValid("email", trim(form.mailFrom))) throw(type = "DotCFPress.Invalid", message = "The sender must be an email address");
                o.update("mail", { from: trim(form.mailFrom ?: ""), fromName: trim(form.mailFromName ?: "") });
                o.update("forms", { rateLimitPerHour: num("rateLimit", 10, 1) });
                break;
            case "code":
                gt = { id: trim(form.gtagId ?: ""), path: trim(form.gtagPath ?: ""), also: trim(form.gtagAlso ?: ""), load: (form.gtagLoad ?: "") == "interaction" ? "interaction" : "now", call: trim(form.gtagCall ?: "") };
                gtClean = app.seo.googleTag(gt);
                if (len(gt.id) && !len(gtClean.id)) throw(type = "DotCFPress.Invalid", message = "The Google tag ID looks like G-XXXXXXX, AW-123456789 or GTM-XXXXXXX");
                if (len(gt.path) && !len(gtClean.path)) throw(type = "DotCFPress.Invalid", message = "The measurement path is a path of the site, like /metrics/");
                if (len(gt.call) && !len(gtClean.call)) throw(type = "DotCFPress.Invalid", message = "The call conversion is the tag ID, a slash and the label, like AW-123456789/AbC-D_efG (a Google tag, not Tag Manager)");
                gt.id = gtClean.id;
                gt.path = gtClean.path;
                gt.also = arrayToList(gtClean.also, ", ");
                o.update("code", { head: form.headCode ?: "", footer: form.footerCode ?: "", googleTag: gt });
                base = function(v, fallback) { var b = lCase(reReplace(trim(v), "[^A-Za-z0-9_-]", "", "all")); return len(b) ? b : fallback; };
                o.update("permalinks", { portfolioBase: base(form.portfolioBase ?: "", "portfolio-item"), portfolioCategoryBase: base(form.portfolioCategoryBase ?: "", "portfolio-category"), portfolioTagBase: base(form.portfolioTagBase ?: "", "portfolio-tag") });
                app.markStale();
                break;
            case "redirects":
                if ((form.action ?: "") == "delete") app.content.deleteRedirect(val(form.id));
                else app.content.addRedirect(form.fromPath ?: "", form.toPath ?: "", val(form.code ?: 301));
                break;
        }
        ui.redirect("settings.cfm?tab=#tab#", "Saved.");
    } catch (any e) {
        arrayAppend(errors, e.message);
    }
}
pages = app.content.listPosts({ type: "page", perPage: 300 }).items;
pageOptions = [{ value: 0, label: "(choose a page)" }];
for (p in pages) arrayAppend(pageOptions, { value: p.id, label: p.title });
ai = o.get("ai", {});
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<nav class="tabs" aria-label="Settings">
  <cfloop array="#tabs#" item="t"><a href="settings.cfm?tab=#t.id#"<cfif t.id eq tab> aria-current="page"</cfif>>#t.label#</a></cfloop>
</nav>
<cfloop array="#errors#" item="err">#ui.notice(ui.e(err), "bad")#</cfloop>
<form method="post" class="panel stack settings-form">
  #ui.csrfField()#
  <input type="hidden" name="tab" value="#tab#">
  <cfswitch expression="#tab#">
    <cfcase value="general">
      <div class="grid-2">
        #ui.field("Site title", ui.input("title", o.get("site.title")), "", "f-title")#
        #ui.field("Tagline", ui.input("tagline", o.get("site.tagline")), "", "f-tagline")#
      </div>
      #ui.field("Site address", ui.input("siteUrl", o.get("site.url"), { placeholder: app.util.requestOrigin() }), "Used in sitemaps, feeds, canonical links and shares. Empty: the address each request came to.", "f-siteUrl")#
      <div class="grid-2">
        #ui.field("Language", ui.input("language", o.get("site.language"), { class: "short" }), "en, en-GB, fr, de…", "f-language")#
        #ui.field("Date format", ui.select("dateFormat", [{ value: "mmmm d, yyyy", label: "November 7, 2026" }, { value: "d mmmm yyyy", label: "7 November 2026" }, { value: "yyyy-mm-dd", label: "2026-11-07" }, { value: "mmm d, yyyy", label: "Nov 7, 2026" }], o.get("site.dateFormat")), "", "f-dateFormat")#
      </div>
      <fieldset><legend>Home page shows</legend>
        <label class="choice"><input type="radio" name="homepage" value="posts"<cfif o.get("site.homepage") neq "page"> checked</cfif>> The latest posts</label>
        <label class="choice"><input type="radio" name="homepage" value="page"<cfif o.get("site.homepage") eq "page"> checked</cfif>> A page</label>
        <div class="grid-2">
          #ui.field("Home page", ui.select("homepagePageId", pageOptions, o.get("site.homepagePageId")), "", "f-homepagePageId")#
          #ui.field("Posts page", ui.select("postsPageId", pageOptions, o.get("site.postsPageId")), "Where the posts are listed when the home page is a page.", "f-postsPageId")#
        </div>
      </fieldset>
      #ui.field("Posts per page", ui.input("postsPerPage", o.get("site.postsPerPage"), { type: "number", class: "short", min: 1 }), "", "f-postsPerPage")#
      #ui.field("Post addresses", ui.select("permalinks", [{ value: "/%postname%/", label: "/sample-post/" }, { value: "/%year%/%monthnum%/%postname%/", label: "/2026/11/sample-post/" }, { value: "/blog/%postname%/", label: "/blog/sample-post/" }, { value: "/%category%/%postname%/", label: "/news/sample-post/" }], o.get("site.permalinks")), "Changing it redirects old addresses of published posts (with automatic redirects on).", "f-permalinks")#
      #ui.field("Pretty links", ui.select("prettyLinks", [{ value: "auto", label: "Automatic (on once a rewritten request arrives)" }, { value: "on", label: "On" }, { value: "off", label: "Off (/index.cfm/…)" }], o.get("site.prettyLinks")), "Pretty links need, in DotCF: Sites, this site, URL rewrite: on, with the Front controller rule (not a file, not a folder: /index.cfm).", "f-prettyLinks")#
      <div class="grid-2">
        #ui.field("Logo", ui.mediaField("logoMediaId", val(o.get("site.logoMediaId"))))#
        #ui.field("Site icon", ui.mediaField("iconMediaId", val(o.get("site.iconMediaId"))), "Square, at least 512 pixels.")#
      </div>
    </cfcase>

    <cfcase value="writing">
      #ui.field("Reading level and time", ui.select("analysis", [{ value: "internal", label: "Measured by DotCFPress (readability formulas)" }, { value: "ai", label: "Asked of the AI (Settings, AI)" }], o.get("content.analysis")), "DotCFPress always measures; with the AI, an editor can also ask for a fuller analysis from the post.", "f-analysis")#
      #ui.toggle("autoAnalyze", o.get("content.autoAnalyze"), "Analyse posts with the AI when they are published")#
      #ui.field("Reading speed", ui.input("wordsPerMinute", o.get("content.wordsPerMinute"), { type: "number", class: "short", min: 100 }), "Words per minute (238 is the average adult reading speed).", "f-wordsPerMinute")#
      <h2>Dashboard</h2>
      <div class="grid-2">
        #ui.field("Pages that need SEO work score under", ui.input("seoTarget", o.get("content.seoTarget", 70), { type: "number", class: "short", min: 1, max: 100 }), "Out of 100, from the checks the editor shows beside each post.", "f-seoTarget")#
        #ui.field("Pages too hard to read are above grade", ui.input("maxGrade", o.get("content.maxGrade", 10), { type: "number", class: "short", min: 1, max: 20 }), "The school grade a text reads at. Around 8 suits most visitors of a business site.", "f-maxGrade")#
      </div>
      <h2>Feed</h2>
      #ui.toggle("feedEnabled", o.get("feed.enabled"), "RSS feed at /feed/")#
      #ui.field("Items", ui.input("feedItems", o.get("feed.items"), { type: "number", class: "short", min: 1 }), "", "f-feedItems")#
      #ui.toggle("feedFullText", o.get("feed.fullText"), "Full text in the feed (else excerpts)")#
    </cfcase>

    <cfcase value="seo">
      <div class="grid-2">
        #ui.field("Title of pages", ui.input("titleTemplate", o.get("seo.titleTemplate")), "{title}, {site}, {sep}, {tagline}", "f-titleTemplate")#
        #ui.field("Title of the home page", ui.input("homeTitle", o.get("seo.homeTitle")), "", "f-homeTitle")#
      </div>
      #ui.field("Separator", ui.input("separator", o.get("seo.separator"), { class: "short" }), "", "f-separator")#
      #ui.field("Home page description", ui.textarea("homeDescription", o.get("seo.homeDescription"), { rows: 2 }), "120–155 characters.", "f-homeDescription")#
      #ui.toggle("noindexSearch", o.get("seo.noindexSearch"), "Keep search results out of search engines")#
      #ui.toggle("noindexArchives", o.get("seo.noindexArchives"), "Keep category and tag pages (and portfolio ones) out of search engines")#
      #ui.toggle("noindexAuthors", o.get("seo.noindexAuthors"), "Keep author pages out of search engines (they repeat the blog when one person writes it)")#
      #ui.toggle("breadcrumbs", o.get("seo.breadcrumbs"), "Breadcrumbs in structured data")#
      #ui.toggle("autoRedirects", o.get("seo.autoRedirects"), "Redirect a published page's old address when it changes")#
      <h2>Who publishes the site</h2>
      <div class="grid-2">
        #ui.field("Kind", ui.select("organizationType", ["Organization", "Person"], o.get("seo.organizationType")), "", "f-organizationType")#
        #ui.field("Name", ui.input("organizationName", o.get("seo.organizationName"), { placeholder: o.get("site.title") }), "", "f-organizationName")#
      </div>
      <div class="grid-2">
        #ui.field("Logo for search engines", ui.mediaField("organizationLogoMediaId", val(o.get("seo.organizationLogoMediaId"))), "Empty: the site logo.")#
        #ui.field("Default share image", ui.mediaField("defaultImageMediaId", val(o.get("seo.defaultImageMediaId"))), "For pages without a featured image. 1200×630 is ideal.")#
      </div>
      <h2>Verification</h2>
      <div class="grid-2">
        #ui.field("Google Search Console", ui.input("verifyGoogle", o.get("seo.verifyGoogle")), "The content of the google-site-verification meta tag.", "f-verifyGoogle")#
        #ui.field("Bing Webmaster Tools", ui.input("verifyBing", o.get("seo.verifyBing")), "", "f-verifyBing")#
        #ui.field("Yandex", ui.input("verifyYandex", o.get("seo.verifyYandex")), "", "f-verifyYandex")#
        #ui.field("Pinterest", ui.input("verifyPinterest", o.get("seo.verifyPinterest")), "", "f-verifyPinterest")#
      </div>
    </cfcase>

    <cfcase value="social">
      <p class="muted">Add the site's profiles. Each one adds what its network reads from pages (X's twitter:site, Mastodon's fediverse:creator and rel=me, Facebook's article:publisher) and goes into the site's structured data as sameAs. Every page has Open Graph and Twitter card tags either way.</p>
      <cfset saved = {}>
      <cfloop array="#o.get('social.profiles', [])#" item="pr"><cfset saved[pr.network] = pr.url></cfloop>
      <div class="grid-2">
        <cfloop array="#app.social.networks()#" item="n">
          #ui.field(n.label, ui.input("profile_" & n.id, saved[n.id] ?: "", { type: "url", placeholder: n.example }), "", "f-profile_" & n.id)#
        </cfloop>
      </div>
      <div class="grid-2">
        #ui.field("X handle", ui.input("xHandle", o.get("social.xHandle"), { placeholder: "@yourname" }), "Empty: taken from the X profile.", "f-xHandle")#
        #ui.field("Facebook app ID", ui.input("facebookAppId", o.get("social.facebookAppId")), "", "f-facebookAppId")#
      </div>
      <fieldset><legend>Share links on posts</legend>
        <div class="checklist inline">
          <cfloop array="#app.social.shareNetworks()#" item="sn"><label><input type="checkbox" name="share" value="#sn.id#"<cfif arrayFindNoCase(o.get('social.share', []), sn.id)> checked</cfif>> #sn.label#</label></cfloop>
        </div>
      </fieldset>
    </cfcase>

    <cfcase value="robots">
      #ui.field("robots.txt", ui.textarea("robotsText", o.get("robots.text"), { rows: 8, class: "mono" }), "Served at /robots.txt. <a href='" & ui.attr(app.siteUrl() & app.router.link('/robots.txt')) & "' target='_blank' rel='noopener'>View</a>", "f-robotsText")#
      #ui.toggle("addSitemap", o.get("robots.addSitemap"), "Add the sitemap's address to robots.txt")#
      #ui.toggle("blockAiCrawlers", o.get("robots.blockAiCrawlers"), "Ask AI training crawlers to stay away")#
      #ui.field("AI crawlers", ui.textarea("aiCrawlers", o.get("robots.aiCrawlers"), { rows: 2 }), "User agents, comma separated.", "f-aiCrawlers")#
      #ui.toggle("llmsTxt", o.get("robots.llmsTxt"), "llms.txt: a summary of the site for language models")#
      <h2>Sitemaps</h2>
      #ui.toggle("sitemapEnabled", o.get("sitemap.enabled"), "XML sitemaps at /sitemap.xml")#
      <div class="checklist">
        #ui.toggle("smPosts", o.get("sitemap.posts"), "Posts")#
        #ui.toggle("smPages", o.get("sitemap.pages"), "Pages")#
        #ui.toggle("smCategories", o.get("sitemap.categories"), "Categories")#
        #ui.toggle("smTags", o.get("sitemap.tags"), "Tags")#
        #ui.toggle("smImages", o.get("sitemap.images"), "Images of each page")#
      </div>
      <p class="muted small">Pages marked noindex, or with another canonical address, are left out.</p>
    </cfcase>

    <cfcase value="media">
      #ui.field("Widths made of each image", ui.input("widths", arrayToList(o.get("media.widths"), ", ")), "Pixels. Browsers pick the smallest that is sharp on their screen.", "f-widths")#
      <div class="grid-2">
        #ui.field("Largest width kept", ui.input("maxWidth", o.get("media.maxWidth"), { type: "number", min: 320 }), "", "f-maxWidth")#
        #ui.field("Quality", ui.input("quality", o.get("media.quality"), { type: "number", min: 30, max: 100 }), "80 is visually lossless for most photos.", "f-quality")#
        #ui.field("Fallback format", ui.select("fallbackFormat", [{ value: "auto", label: "Automatic (JPEG for photos, PNG otherwise)" }, { value: "jpg", label: "JPEG" }, { value: "png", label: "PNG" }], o.get("media.fallbackFormat")), "For the few browsers without WebP, and for social networks.", "f-fallbackFormat")#
        #ui.field("Largest upload", ui.input("maxUploadMb", o.get("media.maxUploadMb"), { type: "number", min: 1 }), "MB. DotCF's site settings may set a lower limit for requests.", "f-maxUploadMb")#
      </div>
      #ui.toggle("keepOriginal", o.get("media.keepOriginal"), "Keep the uploaded original too")#
      #ui.toggle("autoDescribe", o.get("media.autoDescribe"), "Describe and tag new images with the AI")#
    </cfcase>

    <cfcase value="ai">
      <cfscript>
      aiModels = app.llm.anthropicModels();
      aiModelId = ai.provider eq "anthropic" ? app.llm.model() : "";
      aiListed = false;
      for (aiM in aiModels) if (aiM.id eq aiModelId) aiListed = true;
      // The list the page's script works from: each model's limits, efforts and whether it reads images.
      aiModelsJson = serializeJSON(aiModels);
      aiNames = { "low": "Low (fast, cheaper)", "medium": "Medium", "high": "High", "xhigh": "Extra high", "max": "Max (most thorough, slowest)" };
      </cfscript>
      <p class="muted">One connection, used everywhere DotCFPress can use AI: image descriptions and tags, content analysis, SEO suggestions and the writer.</p>
      <div data-ai-settings data-models="#ui.attr(aiModelsJson)#" data-saved-key="#len(ai.apiKey) ? 'yes' : ''#" data-default-model="claude-opus-5-5">
      #ui.field("Provider", ui.select("provider", [{ value: "none", label: "None" }, { value: "anthropic", label: "Anthropic (Claude)" }, { value: "openai", label: "OpenAI" }, { value: "compatible", label: "OpenAI-compatible server" }], ai.provider), "", "f-provider")#
      <div data-ai-for="anthropic openai compatible">
        #ui.field("API key", ui.input("apiKey", "", { type: "password", autocomplete: "off", placeholder: len(ai.apiKey) ? "Saved (…" & right(ai.apiKey, 4) & "). Type to replace." : "" }), "Stored in the site's database.<span data-ai-for=""compatible""> Optional for a local server.</span>", "f-apiKey")#
        <cfif len(ai.apiKey)>#ui.toggle("clearKey", false, "Remove the saved key")#</cfif>
      </div>
      <div data-ai-for="compatible">
        #ui.field("Base URL", ui.input("baseUrl", ai.baseUrl, { placeholder: "https://api.example.com/v1" }), "The server's OpenAI-style address (a local model server, a gateway).", "f-baseUrl")#
      </div>

      <div data-ai-for="anthropic">
        <div class="grid-2">
          <div class="field">
            <label for="f-claudeModel">Model</label>
            <select name="claudeModel" id="f-claudeModel" data-claude-model>
              <cfif !arrayLen(aiModels)><option value="#ui.attr(aiModelId)#">#ui.e(len(aiModelId) ? aiModelId : "claude-opus-5-5")#</option></cfif>
              <cfloop array="#aiModels#" item="aiM"><option value="#ui.attr(aiM.id)#"<cfif aiM.id eq aiModelId> selected</cfif>>#ui.e(aiM.name)##aiM.id eq "claude-opus-5-5" ? " (recommended)" : ""#</option></cfloop>
              <cfif arrayLen(aiModels) and len(aiModelId) and !aiListed><option value="#ui.attr(aiModelId)#" selected>#ui.e(aiModelId)# (not in the list)</option></cfif>
            </select>
            <p class="help" data-claude-model-info></p>
          </div>
          <div class="field">
            <label for="f-claudeVisionModel">Vision model</label>
            <select name="claudeVisionModel" id="f-claudeVisionModel" data-claude-vision>
              <option value="">Same as the model</option>
              <cfloop array="#aiModels#" item="aiM"><cfif aiM.vision><option value="#ui.attr(aiM.id)#"<cfif aiM.id eq ai.visionModel> selected</cfif>>#ui.e(aiM.name)#</option></cfif></cfloop>
              <cfif len(ai.visionModel) and !arrayLen(arrayFilter(aiModels, function(x) { return x.id eq ai.visionModel; }))><option value="#ui.attr(ai.visionModel)#" selected>#ui.e(ai.visionModel)#</option></cfif>
            </select>
            <p class="help">For image descriptions and tags. Only models that read images are listed.</p>
          </div>
        </div>
        <p class="small row"><button class="btn small ghost" type="button" data-claude-refresh>Reload the model list</button><span class="muted" data-claude-status><cfif arrayLen(aiModels)>#arrayLen(aiModels)# models, listed #ui.e(replace(o.get("ai.models.fetchedAt", ""), "T", " "))#.<cfelseif len(ai.apiKey)>The list loads from Anthropic with your key.<cfelse>Enter your API key to load the models it can use.</cfif></span></p>
      </div>

      <div class="grid-2" data-ai-for="openai compatible">
        #ui.field("Model", ui.input("model", ai.provider neq "anthropic" ? ai.model : "", { placeholder: "the model's name, as the provider writes it" }), "", "f-model")#
        #ui.field("Vision model", ui.input("visionModel", ai.provider neq "anthropic" ? ai.visionModel : "", { placeholder: "Empty: the same model" }), "For image descriptions.", "f-visionModel")#
      </div>

      <div class="grid-2" data-ai-for="anthropic openai compatible">
        <div data-ai-for="anthropic" data-claude-effort-field>
          <div class="field">
            <label for="f-effort">Effort</label>
            <select name="effort" id="f-effort" data-claude-effort>
              <cfloop list="low,medium,high,xhigh,max" index="aiLevel"><option value="#aiLevel#"<cfif aiLevel eq (ai.effort ?: "medium")> selected</cfif>>#aiNames[aiLevel]#</option></cfloop>
            </select>
            <p class="help" data-claude-effort-help>How hard Claude thinks for the writer. Analysis and descriptions use low. A level the model doesn't take falls back to the nearest one below.</p>
          </div>
        </div>
        #ui.field("Time limit", ui.input("timeoutSeconds", ai.timeoutSeconds, { type: "number", min: 30 }), "Seconds per request.", "f-timeoutSeconds")#
      </div>
      <div data-ai-for="anthropic openai compatible">
        <div class="row"><button class="btn small" type="button" data-ai-test>Test the connection</button><span class="muted small" data-ai-test-result></span></div>
        <p class="muted small">Used so far: #numberFormat(ai.usage.requests ?: 0)# requests, #numberFormat(ai.usage.inputTokens ?: 0)# tokens in, #numberFormat(ai.usage.outputTokens ?: 0)# out.</p>
      </div>
      </div>
    </cfcase>

    <cfcase value="mail">
      <p class="muted">Mail goes out through the mail server set for this site's server in DotCF (Servers, the server, Mail). DotCFPress only sets the sender.</p>
      <div class="grid-2">
        #ui.field("Sender address", ui.input("mailFrom", o.get("mail.from"), { type: "email", placeholder: "no-reply@your-domain" }), "", "f-mailFrom")#
        #ui.field("Sender name", ui.input("mailFromName", o.get("mail.fromName"), { placeholder: o.get("site.title") }), "", "f-mailFromName")#
      </div>
      #ui.field("Form submissions per address per hour", ui.input("rateLimit", o.get("forms.rateLimitPerHour"), { type: "number", class: "short", min: 1 }), "", "f-rateLimit")#
      <div class="row"><button class="btn small" type="button" data-mail-test>Send a test to #len(me.email) ? ui.e(me.email) : "your email (add it in Your profile)"#</button><span class="muted small" data-mail-test-result></span></div>
    </cfcase>

    <cfcase value="code">
      <cfset gt = app.seo.googleTag()>
      <cfset gtRaw = o.get("code.googleTag", {})>
      <h2>Google tag</h2>
      <p class="muted">Google Ads, Analytics or Tag Manager, at the top of every public page. With DotCF's Google tag gateway (DotCF, Sites, this site, Proxied paths, Google tag gateway), enter the same measurement path: the tag then loads and measures through this site's own address.</p>
      <div class="grid-2">
        #ui.field("Tag or container ID", ui.input("gtagId", gt.id, { class: "mono", placeholder: "AW-123456789, G-XXXXXXX or GTM-XXXXXXX", spellcheck: "false" }), "", "f-gtagId")#
        #ui.field("Measurement path", ui.input("gtagPath", gt.path, { class: "mono", placeholder: "/metrics/", spellcheck: "false" }), "The tag's path in DotCF's gateway. Empty: it loads from www.googletagmanager.com.", "f-gtagPath")#
      </div>
      <div class="grid-2">
        #ui.field("Also set up", ui.input("gtagAlso", gtRaw.also ?: "", { class: "mono", placeholder: "G-XXXXXXX", spellcheck: "false" }), "More Google tag IDs the same tag configures, such as Analytics next to Ads (comma between them). Not for Tag Manager.", "f-gtagAlso")#
        #ui.field("Loads", ui.select("gtagLoad", [{ value: "now", label: "With the page (Google's way)" }, { value: "interaction", label: "On the visitor's first tap, scroll or key (faster pages)" }], gt.load), "Either way gtag() works at once; after a form is sent it loads right away, so the conversion is measured.", "f-gtagLoad")#
      </div>
      #ui.field("Call click conversion", ui.input("gtagCall", gt.call, { class: "mono", placeholder: "AW-123456789/AbC-D_efG", spellcheck: "false" }), "From Google Ads, the conversion action for clicks on your phone number: its send_to (the tag ID, a slash, the label). Every tap or click on a phone link then counts as a conversion. With an Analytics ID, Analytics also gets a click_to_call event either way.", "f-gtagCall")#
      <cfif len(gt.id)>
        <cfif reFindNoCase("googletagmanager\.com/(gtag/js|gtm\.js)|gtag\(\s*'config'", o.get("code.head", "") & o.get("code.footer", ""))>
          #ui.notice("The code below also loads or configures a Google tag. Take that part out, or the tag runs twice.", "warn")#
        </cfif>
        <cfif len(gt.path)><p class="muted small">Check the gateway in a browser: <a href="#ui.attr(app.siteUrl() & gt.path)#healthy" target="_blank" rel="noopener">#ui.e(gt.path)#healthy</a> reads ok.</p></cfif>
        <details><summary class="small">What the pages get</summary><pre class="mono small">#ui.e(app.seo.googleTagSnippet())#</pre></details>
      </cfif>
      <h2>Your own code</h2>
      <p class="muted">Tags for every public page, as you write them: analytics, ads conversion tags, site verification, a chat widget. Only administrators see this; check what you paste here.</p>
      #ui.field("In the head", ui.textarea("headCode", o.get("code.head", ""), { rows: 8, class: "mono", spellcheck: "false" }), "Before &lt;/head&gt;.", "f-headCode")#
      #ui.field("Before the end of the page", ui.textarea("footerCode", o.get("code.footer", ""), { rows: 8, class: "mono", spellcheck: "false" }), "Before &lt;/body&gt; (chat widgets, conversion events).", "f-footerCode")#
      <h2>Portfolio addresses</h2>
      <div class="grid-3">
        #ui.field("Projects", ui.input("portfolioBase", o.get("permalinks.portfolioBase", "portfolio-item")), "/portfolio-item/a-project/", "f-portfolioBase")#
        #ui.field("Portfolio categories", ui.input("portfolioCategoryBase", o.get("permalinks.portfolioCategoryBase", "portfolio-category")), "/portfolio-category/kitchen/", "f-portfolioCategoryBase")#
        #ui.field("Portfolio tags", ui.input("portfolioTagBase", o.get("permalinks.portfolioTagBase", "portfolio-tag")), "", "f-portfolioTagBase")#
      </div>
    </cfcase>

    <cfcase value="redirects">
      <p class="muted">Addresses that moved. DotCFPress adds one when a published page's address changes.</p>
      <div class="grid-3">
        #ui.field("From", ui.input("fromPath", "", { placeholder: "/old-page/" }), "", "f-fromPath")#
        #ui.field("To", ui.input("toPath", "", { placeholder: "/new-page/ or https://…" }), "", "f-toPath")#
        #ui.field("Kind", ui.select("code", [{ value: 301, label: "301 Moved for good" }, { value: 302, label: "302 Moved for now" }, { value: 308, label: "308 Moved for good (keeps the method)" }], 301), "", "f-code")#
      </div>
    </cfcase>
  </cfswitch>
  <div class="row"><button class="btn primary" type="submit">#tab eq "redirects" ? "Add redirect" : "Save"#</button></div>
</form>
<cfif tab eq "redirects">
  <cfset redirects = app.content.listRedirects()>
  <cfif arrayLen(redirects)>
    <table class="table">
      <thead><tr><th>From</th><th>To</th><th>Kind</th><th>Used</th><th><span class="visually-hidden">Actions</span></th></tr></thead>
      <tbody><cfloop array="#redirects#" item="r">
        <tr><td data-label="From"><code>#ui.e(r.from_path)#</code></td><td data-label="To"><code>#ui.e(r.to_path)#</code></td><td data-label="Kind">#r.code#</td><td data-label="Used">#r.hits#</td>
          <td class="actions"><form method="post">#ui.csrfField()#<input type="hidden" name="tab" value="redirects"><input type="hidden" name="id" value="#r.id#"><button class="btn small ghost danger" name="action" value="delete">Delete</button></form></td></tr>
      </cfloop></tbody>
    </table>
  </cfif>
</cfif>
</cfoutput>
<cfinclude template="_footer.cfm">
