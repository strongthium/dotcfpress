/**
 * What a theme's Theme.cfc extends (component extends="core.ThemeBase"). Override register(hooks) to add actions,
 * filters and shortcodes; variables.app is DotCFPress, variables.slug the theme's folder.
 */
component {

    public any function init(required any app, required string slug) {
        variables.app = arguments.app;
        variables.slug = arguments.slug;
        return this;
    }

    public void function register(required any hooks) {}

    /** A setting of this theme (Appearance, Customize), else its default. */
    public any function setting(required string id) {
        return variables.app.themes.setting(arguments.id, variables.slug);
    }

    /** A file of the theme as a URL path. */
    public string function asset(required string path) {
        return "/themes/" & variables.slug & "/" & reReplace(arguments.path, "^/+", "");
    }

}
