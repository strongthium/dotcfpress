/**
 * What a plugin's Plugin.cfc extends (component extends="core.PluginBase"). Override register(hooks) to add actions,
 * filters and shortcodes; activate() and deactivate() run when it is switched on or off in Plugins.
 * variables.app is DotCFPress, variables.slug the plugin's folder, variables.info its plugin.json.
 */
component {

    public any function init(required any app, required string slug, struct info = {}) {
        variables.app = arguments.app;
        variables.slug = arguments.slug;
        variables.info = arguments.info;
        return this;
    }

    public void function register(required any hooks) {}

    public void function activate() {}

    public void function deactivate() {}

    /** A setting from plugin.json "settings" as saved in Plugins, Settings, else its default. */
    public any function setting(required string id) {
        return variables.app.plugins.setting(variables.slug, arguments.id);
    }

    /** A file of the plugin as a URL path (for scripts and styles). */
    public string function asset(required string path) {
        return "/plugins/" & variables.slug & "/" & reReplace(arguments.path, "^/+", "");
    }

    /** A file of the plugin as a full path on disk. */
    public string function file(required string path) {
        return variables.app.path("plugins/" & variables.slug & "/" & reReplace(arguments.path, "^/+", ""));
    }

}
