/**
 * Plugins live in /plugins/<slug>/ with a plugin.json (name, version, description, author, settings, admin) and a
 * Plugin.cfc that extends core.PluginBase. Active ones are loaded when DotCFPress starts; one that fails to load is
 * skipped (and shown in Plugins) instead of taking the site down.
 */
component {

    public any function init(required any app) {
        variables.app = arguments.app;
        variables.loaded = {};
        variables.errors = {};
        return this;
    }

    public array function list() {
        var out = [];
        var dir = variables.app.path("plugins");
        if (!directoryExists(dir)) return out;
        for (var d in directoryList(dir, false, "query")) {
            if (d.type != "Dir" || !reFind("^[a-z0-9][a-z0-9_-]*$", d.name)) continue;
            var i = info(d.name);
            if (structIsEmpty(i)) continue;
            i.active = isActive(d.name);
            i.error = variables.errors[d.name] ?: "";
            arrayAppend(out, i);
        }
        arraySort(out, function(a, b) { return compareNoCase(a.name, b.name); });
        return out;
    }

    public struct function info(required string slug) {
        var file = variables.app.path("plugins/" & arguments.slug & "/plugin.json");
        if (!fileExists(file)) return {};
        var data = variables.app.util.fromJson(fileRead(file, "utf-8"), {});
        if (!isStruct(data)) return {};
        var out = { slug: arguments.slug, name: arguments.slug, version: "", description: "", author: "", settings: [], admin: {} };
        structAppend(out, data, true);
        return out;
    }

    public array function active() { return variables.app.options.get("plugins.active", []); }

    public boolean function isActive(required string slug) { return arrayFindNoCase(active(), arguments.slug) > 0; }

    public any function instance(required string slug) { return variables.loaded[arguments.slug] ?: javacast("null", ""); }

    public void function loadActive() {
        for (var slug in active()) {
            if (!reFind("^[a-z0-9][a-z0-9_-]*$", slug) || !fileExists(variables.app.path("plugins/" & slug & "/Plugin.cfc"))) continue;
            try {
                var p = createObject("component", "/plugins/" & slug & "/Plugin").init(variables.app, slug, info(slug));
                p.register(variables.app.hooks);
                variables.loaded[slug] = p;
            } catch (any e) {
                variables.errors[slug] = e.message;
                cflog(file = "dotcfpress", type = "error", text = "Plugin #slug# could not load: #e.message#");
            }
        }
    }

    public void function activate(required string slug) {
        if (structIsEmpty(info(arguments.slug))) throw(type = "DotCFPress.Invalid", message = "There is no plugin #arguments.slug#");
        var list = duplicate(active());
        if (!arrayFindNoCase(list, arguments.slug)) arrayAppend(list, arguments.slug);
        // It must load before it counts as active.
        var p = createObject("component", "/plugins/" & arguments.slug & "/Plugin").init(variables.app, arguments.slug, info(arguments.slug));
        p.activate();
        variables.app.options.set("plugins.active", list);
        variables.app.markStale();
    }

    public void function deactivate(required string slug) {
        var p = instance(arguments.slug);
        if (!isNull(local.p)) {
            try { p.deactivate(); } catch (any ignored) {}
        }
        var list = arrayFilter(active(), function(s) { return s != slug; });
        variables.app.options.set("plugins.active", list);
        variables.app.markStale();
    }

    public any function setting(required string slug, required string id) {
        var saved = variables.app.options.get("plugins.settings", {});
        if (isStruct(saved[arguments.slug] ?: "") && structKeyExists(saved[arguments.slug], arguments.id)) return saved[arguments.slug][arguments.id];
        for (var s in info(arguments.slug).settings) if (s.id == arguments.id) return s.default ?: "";
        return "";
    }

    public void function saveSettings(required string slug, required struct values) {
        var all = duplicate(variables.app.options.get("plugins.settings", {}));
        all[arguments.slug] = arguments.values;
        variables.app.options.set("plugins.settings", all);
    }

}
