/**
 * DotCFPress itself: one per application, holding every service. Themes, plugins and admin pages reach them
 * through application.dp (in templates also through dp, the template API).
 */
component {

    this.version = "1.0.0";

    public any function init(required string root) {
        variables.root = arguments.root;
        variables.stale = false;
        variables.checkedAt = getTickCount();
        variables.stamp = codeStamp();
        this.util = new core.Util();
        this.hooks = new core.Hooks();
        this.dbError = "";
        this.installed = false;
        try {
            this.db = new core.Db("dp_");
            this.installed = this.db.isInstalled();
            if (this.installed && this.db.installedVersion() < this.db.getSchemaVersion()) this.db.install();
        } catch (any e) {
            this.db = "";
            this.dbError = e.message & (len(e.detail ?: "") ? " " & e.detail : "");
        }
        this.options = new core.Options(isObject(this.db) ? this.db : new core.NoDb());
        this.router = new core.Router(this);
        this.content = new core.Content(this);
        this.media = new core.Media(this);
        this.blocks = new core.Blocks(this);
        this.types = new core.Types(this);
        this.elements = new core.Elements(this);
        this.forms = new core.Forms(this);
        this.seo = new core.Seo(this);
        this.social = new core.Social(this);
        this.readability = new core.Readability(this);
        this.llm = new core.Llm(this);
        this.ai = new core.Ai(this);
        this.users = new core.Users(this);
        this.mailer = new core.Mailer(this);
        this.themes = new core.Themes(this);
        this.plugins = new core.Plugins(this);
        this.front = new core.Front(this);

        this.content.registerShortcodes();
        this.forms.registerShortcodes();
        this.elements.registerShortcodes();
        if (this.installed) {
            this.plugins.loadActive();
            this.themes.loadActive();
        }
        this.hooks.doAction("init", { app: this });
        return this;
    }

    /**
     * False once settings that change hooks (plugins, theme) were saved, or a component changed on disk (a deploy, an
     * edit): the next request starts a fresh DotCFPress. Files are looked at no more than every 5 seconds.
     */
    public boolean function isCurrent() {
        if (variables.stale) return false;
        if (getTickCount() - variables.checkedAt < 5000) return true;
        variables.checkedAt = getTickCount();
        if (codeStamp() != variables.stamp) variables.stale = true;
        return !variables.stale;
    }

    /** The newest change time of the components DotCFPress loads (core, themes, plugins). */
    private string function codeStamp() {
        var newest = "";
        for (var folder in ["core", "themes", "plugins"]) {
            var dir = path(folder);
            if (!directoryExists(dir)) continue;
            for (var f in directoryList(dir, true, "query", "*.cfc")) {
                var stamp = dateTimeFormat(f.dateLastModified, "yyyymmddHHnnssl");
                if (stamp > newest) newest = stamp;
            }
        }
        return newest;
    }

    public void function markStale() { variables.stale = true; }

    /** A path inside the site's folder ("uploads/2026") as a full path. */
    public string function path(string relative = "") {
        var base = reReplace(variables.root, "[\\/]+$", "");
        var rel = reReplace(arguments.relative, "^[\\/]+", "");
        return len(rel) ? base & "/" & rel : base;
    }

    public boolean function isReady() { return this.installed && !len(this.dbError); }

    /** The site's address: Settings, General, Site address, else the one the request came to. */
    /** A file's address with its version (its last change) for caches: /core/assets/blocks.css?v=… (relative to the site). */
    public string function asset(required string relative) {
        var rel = reReplace(arguments.relative, "^[\\/]+", "");
        var stamp = this.version;
        try { stamp = left(hash(getFileInfo(path(rel)).lastModified, "MD5"), 10); } catch (any e) {}
        return "/" & rel & "?v=" & stamp;
    }

    public string function siteUrl() {
        var u = trim(this.options.get("site.url", ""));
        return len(u) ? reReplace(u, "/+$", "") : this.util.requestOrigin();
    }

    public void function renderNotFound() {
        this.front.handle(force404 = true);
    }

}
