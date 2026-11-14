<cfinclude template="_boot.cfm">
<cfscript>
// First run: create the tables, the first administrator, and a little content to start from.
errors = [];
if (app.isReady() && app.users.count() > 0) location("login.cfm", false);

if (cgi.request_method == "POST" && !len(app.dbError)) {
    try {
        if (!app.installed) app.db.install();
        app.options.load();
        if (!len(app.options.get("system.secret", ""))) app.options.set("system.secret", app.util.randomToken(32));
        if ((form.password ?: "") != (form.password2 ?: "")) throw(type = "DotCFPress.Invalid", message = "The two passwords are different");
        // Only a user name and a password: the site's title, tagline and language can be set in Settings later.
        siteTitle = trim(form.siteTitle ?: "");
        if (!len(siteTitle)) siteTitle = len(app.options.get("site.title", "")) ? app.options.get("site.title") : "My site";
        app.options.update("site", { title: siteTitle });
        userId = app.users.save({ username: form.username ?: "", password: form.password ?: "", role: "admin" });

        app.installed = true;
        // Something to look at: a post, an About page, a contact form on a Contact page, and a menu.
        if (app.content.listPosts({ type: "any", status: "any" }).total == 0) {
            app.content.save({ type: "post", status: "published", title: "Hello from DotCFPress",
                content: "<p>This is your first post. Edit it or delete it, then start writing.</p><h2>What is built in</h2><ul><li>Search-friendly pages with sitemaps, structured data and social cards</li><li>Images converted to WebP in every size the page needs</li><li>Forms with spam protection, stored entries and mail</li><li>Reading time and level for every article</li><li>An AI writer and image descriptions once you connect a model</li></ul>",
                categories: ["News"], tags: ["welcome"] }, userId);
            aboutId = app.content.save({ type: "page", status: "published", title: "About", content: "<p>Tell visitors who you are and what this site is about.</p>" }, userId);
            formId = app.forms.save({ title: "Contact", slug: "contact", fields: serializeJSON([
                { label: "Your name", name: "name", type: "text", required: true, width: "half" },
                { label: "Email", name: "email", type: "email", required: true, width: "half" },
                { label: "Message", name: "message", type: "textarea", required: true }
            ]), settings: serializeJSON({ notify: "" }) });
            contactId = app.content.save({ type: "page", status: "published", title: "Contact", content: "<p>Send us a message and we'll get back to you.</p><p>[form slug=""contact""]</p>" }, userId);
            app.options.set("menus.primary", [
                { label: "Home", url: "/" }, { label: "About", postId: aboutId }, { label: "Contact", postId: contactId }
            ]);
        }
        application.dp = new core.App(app.path());
        ui.redirect("login.cfm", "DotCFPress is set up. Sign in with the user name and password you chose.");
    } catch (any e) {
        arrayAppend(errors, e.message);
    }
}
</cfscript>
<cfoutput><!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><meta name="robots" content="noindex">
<title>Set up DotCFPress</title><link rel="icon" href="#app.asset('dp-admin/assets/favicon.svg')#" type="image/svg+xml"><link rel="stylesheet" href="#app.asset('dp-admin/assets/admin.css')#"></head>
<body class="center-page">
<main class="center-card wide">
  <h1>Set up DotCFPress</h1>
  <cfif len(app.dbError)>
    #ui.notice(ui.e(app.dbError), "bad")#
    <h2>Give the site a database</h2>
    <ol class="steps">
      <li>In the DotCF administrator open <strong>Servers</strong>, the site's server, <strong>Databases</strong>, and add one (SQLite needs only a file name; MySQL or MariaDB the host, database, user and password).</li>
      <li>Open <strong>Sites</strong>, this site, <strong>Databases</strong>: tick it and make it the <strong>default database</strong>. Save.</li>
      <li>Reload this page.</li>
    </ol>
  <cfelse>
    <p>Your site uses the database DotCF gives it (#ui.e(app.db.getDialect())#). Mail, response headers, writable folders and who may open this administration are set for the site in DotCF too.</p>
    <cfloop array="#errors#" item="err">#ui.notice(ui.e(err), "bad")#</cfloop>
    <form method="post" class="stack">
      #ui.csrfField()#
      <p class="muted">Choose how you will sign in. Everything else (the site's name, your email, two-step sign-in) can wait for Settings and Your profile.</p>
      #ui.field("User name", ui.input("username", form.username ?: "", { required: true, autocomplete: "username", autofocus: true, autocapitalize: "none", spellcheck: "false", pattern: "[A-Za-z0-9][A-Za-z0-9._\-]{2,59}" }), "3 to 60 letters, digits, dots, dashes or underscores.", "f-username")#
      <div class="grid-2">
        #ui.field("Password", ui.input("password", "", { type: "password", required: true, minlength: 10, autocomplete: "new-password" }), "At least 10 characters.", "f-password")#
        #ui.field("Again", ui.input("password2", "", { type: "password", required: true, autocomplete: "new-password" }), "", "f-password2")#
      </div>
      <details class="setup-more">
        <summary>Site name (optional)</summary>
        #ui.field("Site title", ui.input("siteTitle", form.siteTitle ?: "", { placeholder: "ACME Co." }), "Empty: ""My site"", until you change it in Settings.", "f-siteTitle")#
      </details>
      <button class="btn primary" type="submit">Set up the site</button>
    </form>
  </cfif>
</main>
</body></html>
</cfoutput>
