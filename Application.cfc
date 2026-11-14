/**
 * DotCFPress: a CMS for the DotCF server.
 *
 * Everything the server does for a site stays in the site's DotCF settings: its database (the site's default
 * database), mail, response headers, which folders pages may write (uploads/), and which addresses may open
 * /dp-admin/ (IP-restricted folders). DotCFPress only reads them.
 *
 * Entry points are /index.cfm (every public page, the feed, sitemaps and robots.txt) and the pages in /dp-admin/.
 * Every other .cfm or .cfc in the site answers 404: themes, plugins and core are only ever included.
 */
component {

    this.name = "dotcfpress-" & hash(getDirectoryFromPath(getCurrentTemplatePath()), "MD5");
    this.applicationTimeout = createTimeSpan(7, 0, 0, 0);
    // Keys keep their case in JSON (the administration's scripts, settings, API requests to AI providers).
    this.serialization = { preserveCaseForStructKey: true, preserveCaseForQueryColumn: true };

    // Sessions (and their cookie) only for the administration: public pages stay cookie-free and cacheable.
    variables.adminRequest = reFindNoCase("^/dp-admin/", cgi.script_name) > 0;
    this.sessionManagement = variables.adminRequest;
    this.setClientCookies = variables.adminRequest;
    this.sessionTimeout = createTimeSpan(0, 4, 0, 0);

    public boolean function onApplicationStart() {
        application.dp = new core.App(getDirectoryFromPath(getCurrentTemplatePath()));
        return true;
    }

    public boolean function onRequestStart(required string targetPage) {
        if (!structKeyExists(application, "dp") || !application.dp.isCurrent()) {
            lock scope="application" type="exclusive" timeout="30" {
                if (!structKeyExists(application, "dp") || !application.dp.isCurrent()) onApplicationStart();
            }
        }
        if (!isEntryPoint(arguments.targetPage)) {
            // Not a page of its own (a theme template, a plugin file, a core component): the site's 404.
            application.dp.renderNotFound();
            abort;
        }
        return true;
    }

    private boolean function isEntryPoint(required string page) {
        var p = lCase(replace(arguments.page, "\", "/", "all"));
        if (p == "/index.cfm") return true;
        // Admin pages; files starting with _ are its includes.
        return reFind("^/dp-admin/[a-z0-9-]+\.cfm$", p) > 0;
    }

}
