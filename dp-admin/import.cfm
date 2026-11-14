<cfinclude template="_boot.cfm">
<cfscript>
ui.require("settings");
pageTitle = "Import from WordPress";
nav = "import";
saved = app.options.get("import.wordpressPaths", {});
if (!isStruct(saved)) saved = {};
done = app.options.get("import.wordpress", {});
importedBefore = isStruct(done) && (structCount(done.posts ?: {}) + structCount(done.media ?: {})) > 0;
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<div class="stack" data-wp-import>
  <p class="muted">Bring a WordPress site over from a copy of its database (a <code>.sql</code> dump from phpMyAdmin, mysqldump or Navicat) and its
    <code>wp-content</code> folder: images, posts, pages, portfolio projects, testimonials, categories and tags, the menu, forms (Contact Form 7),
    sliders (Slider Revolution), page builder layouts (WPBakery and the Qode/Edge themes' elements), SEO descriptions, old addresses (as redirects)
    and the site's settings. Nothing in WordPress is changed.</p>

  <form class="panel stack" data-import-form>
    #ui.field("Database dump", ui.input("dump", saved.dump ?: "", { placeholder: "C:\backups\mysite\database.sql", required: "required", spellcheck: "false" }),
      "The full path of the .sql file on this server. A dump may hold other tables too: only WordPress's are read.", "f-dump")#
    #ui.field("wp-content folder", ui.input("wpContent", saved.wpContent ?: "", { placeholder: "C:\backups\mysite\wp-content", spellcheck: "false" }),
      "Where the images are (its uploads folder). The site's folder, or a folder DotCF lets this site read (Sites, the site, Security).", "f-wpContent")#
    #ui.field("Table prefix", ui.input("prefix", saved.prefix ?: "", { placeholder: "Found by itself (wp_, …)", spellcheck: "false" }), "", "f-prefix")#
    <div class="field">#ui.toggle("drafts", true, "Import drafts too (as drafts)")#</div>
    <div class="field">#ui.toggle("allMedia", false, "Every image in the library, not only those the content uses")#</div>
    <div class="field">#ui.toggle("settings", true, "The site's title, homepage, logo, social profiles, custom CSS and the theme's options")#</div>
    <div class="row wrap"><button class="btn" type="submit" data-inspect>Read the database</button></div>
  </form>

  <section class="panel stack" data-import-summary hidden></section>

  <section class="panel stack" data-import-progress hidden>
    <h2>Importing</h2>
    <progress max="100" value="0" data-bar style="width:100%"></progress>
    <p data-status class="muted" aria-live="polite"></p>
  </section>

  <section class="panel stack" data-import-report hidden></section>

  <cfif importedBefore>
  <form class="panel stack" method="post" action="api.cfm?action=import.forget" data-import-forget>
    <p class="muted">An import ran before: running it again updates what it brought over instead of adding it twice. To bring everything in again
      as new, forget the earlier import first.</p>
    <div><button class="btn ghost danger" type="button" data-forget>Forget the earlier import</button></div>
  </form>
  </cfif>
</div>
<script src="#app.asset('dp-admin/assets/import.js')#" defer></script>
</cfoutput>
<cfinclude template="_footer.cfm">
