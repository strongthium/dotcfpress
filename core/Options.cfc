/**
 * Settings, stored as JSON in {options} and kept in memory. get("seo.titleTemplate") reads nested keys; anything
 * not saved yet comes from the defaults below.
 */
component {

    public any function init(required any db) {
        variables.db = arguments.db;
        variables.cache = {};
        load();
        return this;
    }

    public struct function defaults() {
        return {
            "site": {
                "title": "My DotCFPress site",
                "tagline": "Another site on DotCF",
                "url": "",
                "language": "en",
                "dateFormat": "mmmm d, yyyy",
                "timeFormat": "h:nn tt",
                "postsPerPage": 10,
                "homepage": "posts",
                "homepagePageId": 0,
                "postsPageId": 0,
                "permalinks": "/%postname%/",
                "prettyLinks": "auto",
                "iconMediaId": 0,
                "logoMediaId": 0
            },
            "theme": { "active": "aurora", "settings": {} },
            "plugins": { "active": [], "settings": {} },
            "menus": { "primary": [], "footer": [] },
            "seo": {
                "titleTemplate": "{title} {sep} {site}",
                "homeTitle": "{site} {sep} {tagline}",
                "separator": "–",
                "homeDescription": "",
                "noindexArchives": false,
                "noindexAuthors": true,
                "noindexSearch": true,
                "organizationType": "Organization",
                "organizationName": "",
                "organizationLogoMediaId": 0,
                "defaultImageMediaId": 0,
                "verifyGoogle": "",
                "verifyBing": "",
                "verifyYandex": "",
                "verifyPinterest": "",
                "breadcrumbs": true,
                "autoRedirects": true
            },
            "sitemap": { "enabled": true, "posts": true, "pages": true, "categories": true, "tags": false, "images": true },
            "robots": {
                "text": "User-agent: *#chr(10)#Disallow: /dp-admin/#chr(10)#Disallow: /?s=#chr(10)#",
                "addSitemap": true,
                "blockAiCrawlers": false,
                "aiCrawlers": "GPTBot, ChatGPT-User, ClaudeBot, Claude-Web, anthropic-ai, CCBot, Google-Extended, PerplexityBot, Bytespider, Applebot-Extended, meta-externalagent",
                "llmsTxt": true
            },
            "feed": { "enabled": true, "items": 20, "fullText": false },
            "social": {
                "profiles": [],
                "share": ["x", "facebook", "linkedin", "bluesky", "reddit", "email"],
                "xHandle": "",
                "facebookAppId": ""
            },
            "media": {
                "widths": [320, 640, 960, 1280, 1920],
                "maxWidth": 2560,
                "quality": 80,
                "fallbackFormat": "auto",
                "keepOriginal": false,
                "autoDescribe": true,
                "maxUploadMb": 20
            },
            "content": {
                "analysis": "internal",
                "autoAnalyze": true,
                "wordsPerMinute": 238
            },
            "ai": {
                "provider": "none",
                "apiKey": "",
                "baseUrl": "",
                "model": "",
                "visionModel": "",
                "effort": "medium",
                "timeoutSeconds": 180,
                "usage": { "requests": 0, "inputTokens": 0, "outputTokens": 0 }
            },
            "mail": { "from": "", "fromName": "" },
            "forms": { "rateLimitPerHour": 10 },
            "security": { "loginAttempts": 5, "lockMinutes": 15 }
        };
    }

    public void function load() {
        var saved = {};
        try {
            for (var r in variables.db.rows("SELECT name, value FROM {options}")) {
                saved[r.name] = new core.Util().fromJson(r.value, r.value);
            }
        } catch (database e) {
            // Not installed yet: defaults only.
        }
        variables.cache = merge(defaults(), saved);
    }

    /** A setting by dotted path ("seo.titleTemplate"); fallback when there is none. */
    public any function get(required string path, any fallback = "") {
        var node = variables.cache;
        for (var key in listToArray(arguments.path, ".")) {
            if (!isStruct(node) || !structKeyExists(node, key)) return arguments.fallback;
            node = node[key];
        }
        return isNull(local.node) ? arguments.fallback : node;
    }

    /** Saves a top-level group ("seo") or one key in it ("seo.titleTemplate"). */
    public void function set(required string path, any value) {
        var keys = listToArray(arguments.path, ".");
        var top = keys[1];
        var group = structKeyExists(variables.cache, top) ? duplicate(variables.cache[top]) : {};
        if (arrayLen(keys) == 1) {
            group = arguments.value;
        } else {
            var node = group;
            for (var i = 2; i < arrayLen(keys); i++) {
                if (!structKeyExists(node, keys[i]) || !isStruct(node[keys[i]])) node[keys[i]] = {};
                node = node[keys[i]];
            }
            node[keys[arrayLen(keys)]] = arguments.value;
        }
        store(top, group);
        variables.cache[top] = group;
    }

    /** Merges fields into a group, keeping the others. */
    public void function update(required string group, required struct values) {
        var current = duplicate(get(arguments.group, {}));
        if (!isStruct(current)) current = {};
        structAppend(current, arguments.values, true);
        set(arguments.group, current);
    }

    public struct function all() { return duplicate(variables.cache); }

    private void function store(required string name, any value) {
        var json = { value: serializeJSON(arguments.value), cfsqltype: "longvarchar" };
        var exists = variables.db.scalar("SELECT COUNT(*) FROM {options} WHERE name = :n", { n: arguments.name }, 0);
        if (exists > 0) variables.db.query("UPDATE {options} SET value = :v WHERE name = :n", { v: json, n: arguments.name });
        else variables.db.query("INSERT INTO {options} (name, value) VALUES (:n, :v)", { n: arguments.name, v: json });
    }

    /** Defaults with the saved values over them, nested groups merged key by key. */
    private struct function merge(required struct base, required struct over) {
        var out = duplicate(arguments.base);
        for (var k in arguments.over) {
            if (structKeyExists(out, k) && isStruct(out[k]) && isStruct(arguments.over[k])) out[k] = merge(out[k], arguments.over[k]);
            else out[k] = arguments.over[k];
        }
        return out;
    }

}
