/**
 * Themes live in /themes/<slug>/ with a theme.json, templates (.cfm), assets and an optional Theme.cfc (extends
 * core.ThemeBase) that registers hooks. The template for a request is chosen like this, first that exists:
 *
 *   single post   single-<slug>.cfm, single.cfm, index.cfm
 *   other types   single-<type>-<slug>.cfm, single-<type>.cfm, single.cfm, index.cfm   (a project: single-portfolio.cfm)
 *   type listing  archive-<type>.cfm, archive.cfm, index.cfm   (/portfolio-item/)
 *   taxonomy      taxonomy-<taxonomy>-<slug>.cfm, taxonomy-<taxonomy>.cfm, taxonomy.cfm, archive.cfm, index.cfm
 *   page          <template chosen in the editor>, page-<slug>.cfm, page.cfm, index.cfm   (front page: front-page.cfm first)
 *   posts list    home.cfm, index.cfm
 *   category/tag  category-<slug>.cfm / tag-<slug>.cfm, category.cfm / tag.cfm, archive.cfm, index.cfm
 *   author        author.cfm, archive.cfm, index.cfm
 *   search        search.cfm, index.cfm
 *   not found     404.cfm, index.cfm
 *   error         error.cfm, 404.cfm, index.cfm
 *
 * and is wrapped in layout.cfm when the theme has one. See instructions.md for the template API (dp).
 */
component {

    public any function init(required any app) {
        variables.app = arguments.app;
        variables.instance = "";
        return this;
    }

    public array function list() {
        var out = [];
        var dir = variables.app.path("themes");
        if (!directoryExists(dir)) return out;
        for (var d in directoryList(dir, false, "query")) {
            if (d.type != "Dir" || !reFind("^[a-z0-9][a-z0-9_-]*$", d.name)) continue;
            var theme = info(d.name);
            if (!structIsEmpty(theme)) arrayAppend(out, theme);
        }
        arraySort(out, function(a, b) { return compareNoCase(a.name, b.name); });
        return out;
    }

    /** theme.json of a theme, with defaults, or {} when it isn't one. */
    public struct function info(required string slug) {
        var file = variables.app.path("themes/" & arguments.slug & "/theme.json");
        if (!fileExists(file)) return {};
        var data = variables.app.util.fromJson(fileRead(file, "utf-8"), {});
        if (!isStruct(data)) return {};
        var out = { slug: arguments.slug, name: arguments.slug, version: "", description: "", author: "", settings: [], menus: {}, templates: [], screenshot: "" };
        structAppend(out, data, true);
        if (fileExists(variables.app.path("themes/" & arguments.slug & "/screenshot.webp"))) out.screenshot = "/themes/" & arguments.slug & "/screenshot.webp";
        else if (fileExists(variables.app.path("themes/" & arguments.slug & "/screenshot.png"))) out.screenshot = "/themes/" & arguments.slug & "/screenshot.png";
        return out;
    }

    public string function active() {
        var slug = variables.app.options.get("theme.active", "aurora");
        return fileExists(variables.app.path("themes/" & slug & "/theme.json")) ? slug : "aurora";
    }

    public void function activate(required string slug) {
        if (structIsEmpty(info(arguments.slug))) throw(type = "DotCFPress.Invalid", message = "There is no theme #arguments.slug#");
        variables.app.options.set("theme.active", arguments.slug);
        variables.app.markStale();
    }

    /** The active theme's Theme.cfc registers its hooks. */
    public void function loadActive() {
        var slug = active();
        if (!fileExists(variables.app.path("themes/" & slug & "/Theme.cfc"))) return;
        try {
            variables.instance = createObject("component", "/themes/" & slug & "/Theme").init(variables.app, slug);
            variables.instance.register(variables.app.hooks);
        } catch (any e) {
            cflog(file = "dotcfpress", type = "error", text = "Theme #slug# could not load: #e.message#");
        }
    }

    /** A theme setting (Appearance, Customize), else its default in theme.json. */
    public any function setting(required string id, string slug = "") {
        if (!len(arguments.slug)) arguments.slug = active();
        var saved = variables.app.options.get("theme.settings", {});
        if (isStruct(saved[arguments.slug] ?: "") && structKeyExists(saved[arguments.slug], arguments.id)) return saved[arguments.slug][arguments.id];
        for (var s in info(arguments.slug).settings) if (s.id == arguments.id) return s.default ?: "";
        return "";
    }

    public void function saveSettings(required string slug, required struct values) {
        var all = duplicate(variables.app.options.get("theme.settings", {}));
        all[arguments.slug] = arguments.values;
        variables.app.options.set("theme.settings", all);
    }

    public array function templateCandidates(required struct ctx) {
        var r = arguments.ctx.route;
        switch (r.type) {
            case "single":
                if (arguments.ctx.post.type != "post")
                    return ["single-#arguments.ctx.post.type#-#arguments.ctx.post.slug#.cfm", "single-#arguments.ctx.post.type#.cfm", "single.cfm", "index.cfm"];
                return ["single-#arguments.ctx.post.slug#.cfm", "single.cfm", "index.cfm"];
            case "taxonomy":
                return ["taxonomy-#r.taxonomy#-#arguments.ctx.term.slug#.cfm", "taxonomy-#r.taxonomy#.cfm", "taxonomy.cfm", "archive.cfm", "index.cfm"];
            case "typeArchive":
                return ["archive-#r.postType#.cfm", "archive.cfm", "index.cfm"];
            case "page":
                var list = [];
                if (structKeyExists(r, "isFront") && r.isFront) arrayAppend(list, "front-page.cfm");
                if (len(arguments.ctx.post.template) && reFind("^[a-z0-9_-]+\.cfm$", arguments.ctx.post.template)) arrayAppend(list, arguments.ctx.post.template);
                arrayAppend(list, "page-#arguments.ctx.post.slug#.cfm");
                arrayAppend(list, "page.cfm");
                arrayAppend(list, "index.cfm");
                return list;
            case "home": case "posts":
                return ["home.cfm", "index.cfm"];
            case "category": case "tag":
                return ["#r.type#-#arguments.ctx.term.slug#.cfm", "#r.type#.cfm", "archive.cfm", "index.cfm"];
            case "author":
                return ["author.cfm", "archive.cfm", "index.cfm"];
            case "search":
                return ["search.cfm", "index.cfm"];
            case "error":
                return ["error.cfm", "404.cfm", "index.cfm"];
            case "comingSoon":
                return ["coming-soon.cfm", "404.cfm", "index.cfm"];
            default:
                return ["404.cfm", "index.cfm"];
        }
    }

    /** The page's HTML. */
    public string function render(required struct ctx) {
        var slug = active();
        var file = "";
        for (var candidate in templateCandidates(arguments.ctx)) {
            if (fileExists(variables.app.path("themes/" & slug & "/" & candidate))) { file = candidate; break; }
        }
        if (!len(file)) { slug = "aurora"; file = "index.cfm"; }
        return new core.Template(variables.app, arguments.ctx, slug).renderPage(file);
    }

}
