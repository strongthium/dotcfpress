# Porting WordPress themes and plugins to DotCFPress

These instructions are for an AI assistant (or a developer) given the path to a WordPress theme or plugin and asked to
rewrite it for **DotCFPress**, a CMS written in CFML that runs on the **DotCF** server. Read all of it before writing
code. The result must run without any change to DotCF or to DotCFPress's `core/`.

---

## 1. How DotCFPress differs from WordPress

| Concern | WordPress | DotCFPress |
|---|---|---|
| Language | PHP | CFML (script components `.cfc`, templates `.cfm`) on DotCF |
| Database | `wp-config.php` credentials, `$wpdb` | The **site's default database, defined in the site's own DotCF settings** (Sites, the site, Databases). Never configure a connection. Use `app.db` (§6). SQLite or MySQL/MariaDB. |
| Mail | `wp_mail()`, SMTP plugins | `app.mailer.send()` through the **site's DotCF mail settings** (Sites, the site, Mail). Never ship SMTP settings. |
| Response headers, CSP, HSTS, CORS | Plugins / `.htaccess` | **DotCF site configuration** (Sites, the site, Headers). Don't send them from a theme or plugin. |
| File permissions | `wp-content/uploads` writable by PHP | DotCF keeps sites read-only. Only folders listed in **DotCF, Sites, the site, Security, Writable** can be written (DotCFPress needs `uploads`). A plugin that writes files must say which folder in its description, and the site owner adds it there. |
| Restricting `/wp-admin` | Plugins, `.htaccess` | **DotCF IP-restricted folders** for `/dp-admin/`. The public site never depends on anything in `/dp-admin/`. |
| Rewrites / pretty links | `.htaccess`, `add_rewrite_rule` | One rule in the **site's DotCF URL rewrite** settings (the "Front controller" preset: not a file, not a folder, rewrite to `/index.cfm`), like WordPress's own `.htaccess`. DotCFPress's router resolves the path from `cgi.http_x_original_url`. A plugin needing its own URLs listens to the `template_redirect` action (§4), never adds server rules. |
| SEO, sitemaps, robots.txt, Open Graph, schema.org, redirects | Yoast / Rank Math / … | **Built in** (`core/Seo.cfc`, `core/Social.cfc`, redirects in Content). Don't port SEO plugins; port only extra behaviour through the filters in §5. |
| Image optimisation, WebP, srcset | Plugins | **Built in** (`core/Media.cfc`): every image becomes WebP at several widths plus a fallback; `<picture>` with srcset is generated. |
| Forms | Contact Form 7, Gravity, … | **Built in** (`core/Forms.cfc`), with entries, mail and spam protection. Port a form plugin only for features DotCFPress lacks, through the form filters. |
| Block editor, page builders | Gutenberg, WPBakery, Elementor | **Built in**: the page builder (sections of columns of elements, edited by drag and drop; the layout is kept in `posts.blocks` and saved as the post's HTML). Rebuild page-builder layouts with its elements; a custom block becomes a `block_<type>` filter (§4.3) that returns its HTML. |
| AI | Plugins with their own keys | **One connection** in Settings, AI, used through `app.llm` (§7). Never ask for a separate API key. |
| Page caching, minification, security hardening | Plugins | Out of scope: DotCF and the site configuration handle these. Don't port them. |

So the first step of every port is to **decide what not to port**. Anything that DotCF or DotCFPress's core already
handles is dropped, and the report says so.

---

## 2. Layout of a DotCFPress site

```
/Application.cfc        entry points, sessions only under /dp-admin/
/index.cfm              every public page (calls core/Front.cfc)
/core/                  DotCFPress itself — never edit when porting
/themes/<slug>/         themes
/plugins/<slug>/        plugins
/dp-admin/              the administration
/uploads/               media (written by DotCFPress only)
```

Only `/index.cfm` and `/dp-admin/*.cfm` can be requested. Any other `.cfm` or `.cfc` answers 404, so theme and
plugin files can't be opened directly. They are only ever included. Don't create other entry points. A plugin that
needs an endpoint registers a route through the `template_redirect` action (§5), or adds an admin page (§4.4).

Slugs (folder names) use lower-case letters, digits, `-` and `_`.

---

## 3. Themes

### 3.1 Files

```
themes/<slug>/
  theme.json           name, version, description, author, menus, templates, settings
  Theme.cfc            optional: extends core.ThemeBase, registers hooks (functions.php)
  layout.cfm           optional: the page around every template (header.php + footer.php)
  index.cfm            required fallback for every kind of page
  single.cfm  page.cfm  home.cfm  front-page.cfm  archive.cfm  category.cfm  tag.cfm
  author.cfm  search.cfm  404.cfm  error.cfm   page-<slug>.cfm  single-<slug>.cfm
  category-<slug>.cfm  tag-<slug>.cfm
  partials/<name>.cfm  template parts
  assets/              css, js, fonts, images
  screenshot.webp|png  shown in Appearance
```

`theme.json`:

```json
{
  "name": "Theme name", "version": "1.0.0", "description": "…", "author": "…",
  "menus": { "primary": "Main menu", "footer": "Footer menu" },
  "templates": [ { "file": "page-full.cfm", "label": "Full width" } ],
  "settings": [
    { "id": "accentColor", "label": "Accent colour", "type": "color", "default": "#3b5bdb" },
    { "id": "showShare", "label": "Show share links", "type": "bool", "default": true },
    { "id": "heroText", "label": "Hero text", "type": "text", "default": "" }
  ]
}
```

Setting types: `text`, `textarea`, `color`, `bool`, `number`, `select` (with `"options": ["a","b"]`), `media`
(a media id). They appear in Appearance, Customize and are read with `dp.setting("id")`. They replace the WordPress
Customizer and theme mods.

### 3.2 Template hierarchy

| Request | Templates tried, first that exists |
|---|---|
| single post | `single-<slug>.cfm`, `single.cfm`, `index.cfm` |
| page | `front-page.cfm` (front page only), the template chosen in the editor, `page-<slug>.cfm`, `page.cfm`, `index.cfm` |
| posts listing (home / posts page) | `home.cfm`, `index.cfm` |
| category / tag | `category-<slug>.cfm` / `tag-<slug>.cfm`, `category.cfm` / `tag.cfm`, `archive.cfm`, `index.cfm` |
| author | `author.cfm`, `archive.cfm`, `index.cfm` |
| search | `search.cfm`, `index.cfm` |
| not found | `404.cfm`, `index.cfm` |
| server error | `error.cfm`, `404.cfm`, `index.cfm` |

If `layout.cfm` exists, the template's output goes into it, and the layout places it with `#dp.body()#`. A template
that writes the whole page itself calls `dp.noLayout()`. There is no `get_header()`/`get_footer()`: split
header.php/footer.php into `layout.cfm`, or into partials the layout includes.

### 3.3 The template API: `dp`

Inside every template, partial and layout, `dp` is the template API (`core/Template.cfc`). Text it returns is
already escaped for HTML. Methods that take a post `p` default to the current post or page.

| WordPress | DotCFPress |
|---|---|
| `language_attributes()` | `lang="#dp.lang()#"` |
| `wp_head()` | `#dp.head()#` (title, meta, canonical, Open Graph, cards, JSON-LD, and the `head` action) |
| `wp_footer()` | `#dp.footer()#` |
| `body_class()` | `class="#dp.bodyClass()#"` |
| `bloginfo('name')` / `('description')` / `home_url()` | `dp.site("title")`, `dp.site("tagline")`, `dp.site("url")` |
| `the_custom_logo()` | `#dp.logo("class")#` |
| `wp_nav_menu(['theme_location'=>'primary'])` | `#dp.menu("primary", "menu-class")#`, `dp.hasMenu("primary")` |
| `get_search_form()` | `#dp.searchForm()#` |
| `have_posts()` / The Loop | `<cfif dp.hasPosts()><cfloop array="#dp.posts()#" item="p">…</cfloop></cfif>` |
| `the_title()` / `get_the_title($p)` | `#dp.title()#` / `#dp.title(p)#` |
| `the_permalink()` | `#dp.permalink(p)#` |
| `the_content()` | `#dp.content()#` (shortcodes, responsive images, heading anchors, `the_content` filter) |
| `the_excerpt()` | `#dp.excerpt(p, 40)#` |
| `the_date()` / `get_the_date('c')` | `#dp.date(p)#`, `#dp.date(p, "d mmm yyyy")#` / `#dp.isoDate(p)#` |
| `the_modified_date('c')` | `#dp.modifiedIso(p)#` |
| `the_author()`, `get_author_posts_url()` | `dp.author(p)` → `{name, url, bio}` |
| `the_category()` / `the_tags()` | `dp.categories(p)` / `dp.tags(p)` → `[{name, url, slug}]` |
| `has_post_thumbnail()` / `the_post_thumbnail('large')` | `dp.hasFeaturedImage(p)` / `#dp.featuredImage(p, {sizes: "…", class: "…", eager: true})#` |
| `the_posts_pagination()` | `#dp.pagination("Newer", "Older")#` |
| `previous_post_link()` / `next_post_link()` | `dp.adjacent(p)` → `{prev: {title, url}, next: {…}}` |
| related posts plugins | `dp.related(p, 3)` (array of posts) |
| `is_home()`, `is_front_page()`, `is_single()`, `is_page()`, `is_archive()`, `is_search()`, `is_404()` | `dp.isHome()`, `dp.isFront()`, `dp.isSingle()`, `dp.isPage()`, `dp.isArchive()`, `dp.isSearch()`, `dp.is404()` |
| `the_archive_title()` / `the_archive_description()` | `#dp.archiveTitle()#` / `#dp.archiveDescription()#` |
| `get_search_query()` | `#dp.searchQuery()#` |
| `get_template_part('parts/card', null, $args)` | `#dp.partial("card", {post: p})#` — the partial reads `args.post` |
| `get_theme_file_uri('assets/x.css')`, `wp_enqueue_style/script` | `#dp.asset("assets/x.css")#` (versioned) in `layout.cfm` |
| `get_theme_mod('x')` | `dp.setting("x")` |
| `get_option('blogname')` | `dp.option("site.title")` |
| `do_action('x')` in a template | `#dp.hook("x", {…})#` |
| `apply_filters('x', $v)` | `dp.filter("x", v, {…})` |
| `esc_html()`, `esc_attr()` | `dp.e(text)`, `dp.attr(text)` |
| breadcrumbs plugins | `#dp.breadcrumbs()#` |
| share buttons plugins | `#dp.share(p)#`, `#dp.socialLinks()#` |
| reading time plugins | `dp.readingTime(p)` (minutes), `dp.readingLevel(p)` |
| contact form shortcode in a template | `#dp.showForm("contact")#` |
| `home_url('/about/')` | `#dp.link("/about/")#` (gives the pretty or `/index.cfm/…` form, whichever the site uses) |
| `$post` global | `dp.post()` (a struct: `id, type, title, slug, content, excerpt, published_at, updated_at, featured_media_id, reading_minutes, reading_level, word_count, …`) |
| request data | `dp.ctx()` → `{route, posts, post, term, author, query, pagination}` |
| `get_posts()`, `WP_Query` | `dp.app().content.listPosts({type: "post", perPage: 5, termId: …, search: …})` → `{items, total, pages}` |

**Variables inside templates.** Templates are included into the template component, so variables set in one template
are seen by the partials it renders. Use distinct names, never name a variable after a `dp` method (`post`, `title`,
`content`, …), and pass data to partials through `args`.

### 3.4 Writing templates

- Use tag syntax with `<cfoutput>` around HTML, and `<cfscript>` for logic that is more than a line.
- Escape everything that isn't already escaped by `dp`: `#dp.e(value)#` in text and `#dp.attr(value)#` in attributes.
  `#` in literal text inside `<cfoutput>` is written `##` (CSS colours, anchors).
- Don't use `<cfinclude>` with paths built from request data.
- Keep JavaScript optional for reading. Load scripts with `defer`, and don't load jQuery unless the original
  depends on it heavily.
- Images: use `dp.featuredImage()` or images the editor inserted (they render as `<picture>`). Don't hard-code
  `<img>` sizes or lazy-loading libraries. Give the main image at the top `eager: true`.
- Accessibility: keep the skip link, landmarks (`header`, `nav`, `main`, `footer`), `aria-current` (the menu sets it),
  visible focus, and labels on form controls.
- Don't print `<title>`, meta descriptions, canonical links, Open Graph, Twitter cards or JSON-LD: `dp.head()` does.
  Add to them through filters (§5).

### 3.5 Theme.cfc (functions.php)

```cfc
component extends="core.ThemeBase" {
    public void function register(required any hooks) {
        arguments.hooks.addAction("head", this, "preloadFont");
        arguments.hooks.addFilter("body_class", this, "addClasses");
        arguments.hooks.addShortcode("pullquote", this, "pullquote");
    }
    public void function preloadFont(struct ctx, any dp) {
        writeOutput('<link rel="preload" href="#asset("assets/font.woff2")#" as="font" type="font/woff2" crossorigin>');
    }
    public array function addClasses(required array value, struct ctx) {
        arrayAppend(arguments.value, "has-hero");
        return arguments.value;
    }
    public string function pullquote(struct attrs = {}, string content = "") {
        return '<blockquote class="pullquote">#arguments.content#</blockquote>';
    }
}
```

`variables.app` is DotCFPress; `setting(id)` and `asset(path)` are inherited. `add_theme_support`, `register_nav_menus`,
`register_sidebar` and `add_image_size` have no equivalent call: menus go in `theme.json`, image sizes are the site's
media settings (`sizes` in `featuredImage` tells browsers which one to pick), and widget areas become partials or
actions (§3.6).

### 3.6 Widgets and sidebars

DotCFPress has no widget system. Turn a theme's sidebar into:

- a partial (`partials/sidebar.cfm`) built from `dp` calls (recent posts, categories via
  `dp.app().content.listTerms("category", true)`, search form, social links), plus
- an action at its end (`#dp.hook("sidebar")#`) so plugins can add blocks.

Configurable parts become theme settings.

---

## 4. Plugins

### 4.1 Files

```
plugins/<slug>/
  plugin.json      name, version, description, author, settings, admin
  Plugin.cfc       extends core.PluginBase
  admin.cfm        optional page in the administration
  assets/          css, js
```

`plugin.json`:

```json
{
  "name": "My plugin", "version": "1.0.0", "description": "What it does. Folders it writes, if any.", "author": "…",
  "settings": [ { "id": "limit", "label": "How many", "type": "number", "default": 5, "help": "…" } ],
  "admin": { "title": "My plugin", "file": "admin.cfm" }
}
```

Settings appear under Plugins, the plugin, Settings, and are read with `setting("id")`. They replace the Settings API,
`register_setting` and options pages. `admin.cfm` is included in an administration page with `app`, `ui` (form
helpers, `ui.csrfField()`), `me` (the signed-in user) and `plugin` (the plugin's instance). Forms there POST to
`plugin.cfm?slug=<slug>`, include `#ui.csrfField()#`, and set `action` to something other than `settings`.

### 4.2 Plugin.cfc

```cfc
component extends="core.PluginBase" {
    public void function register(required any hooks) {
        arguments.hooks.addFilter("the_content", this, "addBox", 20);
        arguments.hooks.addAction("footer", this, "printScript");
        arguments.hooks.addShortcode("box", this, "box");
    }
    public void function activate() { /* create tables (§6), defaults */ }
    public void function deactivate() {}
    public string function addBox(required string value, struct post = {}) {
        return arguments.value & '<aside class="box">…</aside>';
    }
    public void function printScript(struct ctx, any dp) {
        writeOutput('<script src="#asset("assets/box.js")#" defer></script>');
    }
    public string function box(struct attrs = {}, string content = "") {
        return '<div class="box box-#variables.app.util.attr(arguments.attrs.type ?: "info")#">#arguments.content#</div>';
    }
}
```

Inherited: `variables.app` (DotCFPress), `variables.slug`, `variables.info` (plugin.json), `setting(id)`,
`asset(path)` (URL), `file(path)` (disk path).

Handlers are **public methods**, registered as the component plus the method name. They get named arguments:

- actions: the struct passed to the action (for example `ctx` and `dp` for `head` and `footer`)
- filters: `value` plus the filter's arguments, and they return the new value
- shortcodes: `attrs` (lower-case keys), `content` (between `[tag]` and `[/tag]`) and `tag`

### 4.3 Hooks DotCFPress runs

| Name | Kind | Arguments | WordPress equivalent |
|---|---|---|---|
| `init` | action | `app` | `init` |
| `template_redirect` | action | `route` | `template_redirect` |
| `head` | action | `ctx, dp` | `wp_head` |
| `footer` | action | `ctx, dp` | `wp_footer` |
| `before_content` / `after_content` | action (Aurora) | `post` | theme hooks |
| `post_saved` | action | `post, previous` | `save_post` |
| `post_deleted` | action | `id` | `delete_post` |
| `media_uploaded` | action | `media` | `add_attachment` |
| `form_submitted` | action | `form, values` | form plugins' hooks |
| `the_content` | filter | `value, post` | `the_content` |
| `the_title` | filter | `value, post` | `the_title` |
| `the_excerpt` | filter | `value, post` | `get_the_excerpt` |
| `document_title` | filter | `value, ctx` | `document_title_parts` / `pre_get_document_title` |
| `head_tags` | filter | `value` (array of tag strings), `ctx` | `wp_head` output from SEO plugins |
| `og_tags` | filter | `value` (struct property → content), `ctx` | `wpseo_opengraph_*` |
| `body_class` | filter | `value` (array), `ctx` | `body_class` |
| `menu_items` | filter | `value` (array of items; an item's `children` are its sub-items, three levels at most), `location` | `wp_nav_menu_objects` |
| `blocks_html` | filter | `value` (the HTML of a page builder layout), `doc` | `render_block` (for the whole post) |
| `block_<type>` | filter | `value` (empty), `settings`, `element` | `register_block_type` render callback: the HTML of a page builder element of that type |
| `robots_txt` | filter | `value` | `robots_txt` |
| `llms_txt` | filter | `value` | — |
| `sitemap_entries` | filter | `value` (array of `{loc, lastmod, images}`), `part` | `wp_sitemaps_*` |
| `seo_analysis` | filter | `value` (array of checks), `input` | SEO plugin checks |
| `form_fields` | filter | `value` (fields), `form` | form plugins |
| `form_validate` | filter | `value` (errors struct), `form, values` | form plugins |

Themes and plugins can define and run their own hooks with `hooks.doAction`/`hooks.applyFilters` (or
`dp.hook`/`dp.filter` in templates).

### 4.4 Endpoints, AJAX and REST

There is no `admin-ajax.php` or REST API to extend. Instead:

- **Public**: listen to `template_redirect`. Check `arguments.route.path` (say `/my-plugin/feed.json`; the route type
  will be `notfound` for paths DotCFPress doesn't know), write the response (`cfheader`, `cfcontent`, `writeOutput`),
  then `abort`. Validate input and rate-limit with `cachePut`/`cacheGet`.
- **Administration**: an `admin.cfm` page (§4.1) for forms. For scripts, POST back to that page with the CSRF token.
- Public forms should be DotCFPress forms (§4.5) rather than custom endpoints.

### 4.5 Forms

Use the built-in forms where you can: create the form in Forms and place `[form slug="…"]`. To extend them, use
`form_fields` (add or change fields), `form_validate` (extra checks: return the errors struct with `fieldName: "message"`
added), and `form_submitted` (send to a CRM, a webhook, …). For outgoing HTTP use `cfhttp` with a timeout.

---

## 5. Converting PHP to CFML

| PHP / WordPress | CFML / DotCFPress |
|---|---|
| `add_action('x', 'fn', 10)` | `hooks.addAction("x", this, "fn", 10)` |
| `add_filter('x', 'fn')` | `hooks.addFilter("x", this, "fn")` |
| `add_shortcode('x', 'fn')` | `hooks.addShortcode("x", this, "fn")` |
| `get_option('x')` / `update_option` | `setting("x")` (plugin.json settings), or `variables.app.options.get("plugin_<slug>.x")` / `.set(…)` for internal state |
| transients | `cachePut(key, value, createTimeSpan(…))`, `cacheGet(key)` |
| `$wpdb->get_results($wpdb->prepare(…))` | `variables.app.db.rows("SELECT … WHERE x = :x", { x: value })` |
| `$wpdb->insert('table', $data)` | `variables.app.db.insert("table", data)` (table name without the prefix; returns the id) |
| `$wpdb->prefix . 'table'` | `{table}` inside SQL given to `app.db` |
| `wp_remote_get/post` | `cfhttp(url = …, method = "GET", timeout = 15, result = "local.res")` |
| `wp_mail($to, $s, $html)` | `variables.app.mailer.send(to, subject, html, replyTo)` |
| `esc_html`, `esc_attr`, `esc_url` | `variables.app.util.e()`, `.attr()`; reject `javascript:` URLs |
| `wp_kses_post` | `variables.app.ai.cleanHtml(html)` |
| `sanitize_title` | `variables.app.util.slugify(text)` |
| `wp_nonce_field` / `check_admin_referer` | `ui.csrfField()` in admin forms (checked for every admin POST) |
| `current_user_can('manage_options')` | in admin pages: `ui.require("settings")` / `ui.can("settings")` |
| `wp_upload_dir()` | `variables.app.path("uploads")`; prefer `app.media.importFile(path, name)` so files join the library |
| `get_post($id)` | `variables.app.content.getPost(id)` |
| `get_permalink($post)` | `variables.app.router.postUrl(post)` (path) / `.absolute(path)` (full URL) |
| `wp_get_attachment_image($id)` | `variables.app.media.picture(variables.app.media.get(id), {…})` |
| `__()`, `_e()` | write the text directly; DotCFPress has no translation layer yet |
| `json_encode` / `json_decode` | `serializeJSON` / `deserializeJSON` |
| arrays | CFML arrays start at **1**; structs are case-insensitive |
| `$x ?? 'd'` | `x ?: "d"` |
| string concat `.` | `&` |
| `==` loose comparison | `==` (CFML compares numbers and strings loosely too); `compare()` for case-sensitive text |

CFML style used across DotCFPress: script components, `var` for every local variable, `arguments.` and `variables.`
prefixes, named arguments in struct literals, early returns, no `evaluate()`, no `<cfinclude>` of request-chosen paths,
query parameters always bound (never concatenate values into SQL).

---

## 6. Data

Prefer what exists: posts and pages (`type`), categories and tags, media (with tags), forms and entries, options.
WordPress custom post types become pages under a parent, posts in a category, or a plugin table.

A plugin that needs its own table creates it in `activate()`, portable to SQLite and MySQL:

```cfc
public void function activate() {
    var my = variables.app.db.getDialect() == "mysql";
    variables.app.db.query("CREATE TABLE IF NOT EXISTS {rp_votes} ("
        & (my ? "id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY" : "id INTEGER PRIMARY KEY AUTOINCREMENT")
        & ", post_id " & (my ? "INT UNSIGNED" : "INTEGER") & " NOT NULL DEFAULT 0"
        & ", created_at " & (my ? "VARCHAR(19)" : "TEXT") & " NOT NULL DEFAULT '')"
        & (my ? " ENGINE=InnoDB DEFAULT CHARSET=utf8mb4" : ""));
}
```

Name tables `{<short plugin prefix>_<name>}`. Store dates with `variables.app.util.dbDate()` (text,
`yyyy-mm-dd HH:nn:ss`). Use `LIMIT :n OFFSET :o` with bound integers. Avoid functions that differ between the two
databases (`NOW()`, `IFNULL` vs `COALESCE`: use `COALESCE`; date maths: compute in CFML).

Keep the number of queries a page makes small and fixed. WordPress pages run a query per post, image and term they
show (its `postmeta` and `term_relationships` lookups), which is where its time to first byte goes:

- Index every column a page filters or joins on, and add new indexes at the end of a table's list (core/Db.cfc).
  Give link tables a composite primary key, as `post_terms (post_id, term_id)`, never a heap.
- Don't query inside a loop over posts. `app.content.listPosts()` and `related()` already read the listing's
  featured images (and its categories when addresses hold them) in one query each. For other lists, call
  `app.content.preloadPosts(ids)`, `app.content.preloadTerms(postIds, taxonomy)` or `app.media.preload(ids)` first.
  After that, `getPost()`, `termsOf()` and `media.get()` answer from the request's cache.
- Wrap several writes in `app.db.atomic(function() { … })`: one commit instead of one per row (on SQLite each commit
  waits for the disk). An error rolls all of it back; atomic() inside atomic() joins the outer one.
- Keep long work (feeds, AI calls, image encoding) out of a page's request: run it in a `thread`.

### 6.1 Moving a site's content: Import

Administration, Import reads a WordPress database dump and its `wp-content` folder (core/WpImport.cfc): images
(re-encoded into the media library, with their alt text and captions), terms, posts, pages, custom post types that
have a DotCFPress type, forms (Contact Form 7), Slider Revolution sliders, menus, SEO fields (Yoast, Easy WP Meta
Description, Add Meta Tags), old slugs and old image addresses as redirects, and site settings. WPBakery layouts and
their theme elements become page builder layouts in core/WpBakery.cfc. It runs again without doubling anything (it
remembers WordPress ids in the option `import.wordpress`).

When porting a theme or plugin whose content should come along:

- Its post types: map them in `typeMap` (and its taxonomies in `taxMap`) in WpImport.cfc, and read its post meta in
  `importPost()` into the DotCFPress type's `meta` fields.
- Its page builder elements: add a `case` to `elementOf()` in WpBakery.cfc that returns builder elements. Anything
  without a case is kept as an HTML element and listed in the import's notes, so check the notes after an import.
- Its theme options: map them to the DotCFPress theme's settings as `ratioToClassic()` does for Ratio and Classic.
- Code the old theme printed from its own PHP files (analytics, chat widgets, verification tags) is not in the
  database: put it in Settings, Code.

---

## 7. AI features

Use the site's single connection, never a key of your own:

```cfc
if (variables.app.llm.isConfigured()) {
    var summary = variables.app.llm.text("You summarise articles.", "Summarise: " & text, { maxTokens: 800, effort: "low" });
    var data = variables.app.llm.json(systemPrompt, userPrompt, {
        "type": "object",
        "properties": { "title": { "type": "string" }, "tags": { "type": "array", "items": { "type": "string" } } },
        "required": ["title", "tags"], "additionalProperties": false
    });
    // Vision: pass the image as binary (or base64) with its media type.
    var described = variables.app.llm.json(systemPrompt, "Describe this image.", schema, { image: fileReadBinary(path), mediaType: "image/jpeg" });
}
```

Schemas must list every property in `required` and set `additionalProperties: false` on every object. Calls can take
tens of seconds: make them from the administration or on save, not while a visitor waits. Catch errors: a failed AI
call must never break a page.

---

## 8. Security checklist

- Escape all output (`e`, `attr`, `dp.e`, `dp.attr`). Treat post content as trusted HTML only because editors wrote it.
  Clean anything else with `app.ai.cleanHtml()`.
- Bind every SQL value. Never build table or column names from input.
- No new entry points. Templates and plugin files can't be requested anyway; don't work around that.
- Validate and limit every public input (length, type, rate with `cachePut`).
- Never write outside `uploads/` unless the plugin's description names the folder the site owner must make writable.
- No `cfexecute`, no reading files outside the site (DotCF blocks it by default and the owner must not need to lift it).
- Admin actions are POST with the CSRF token and a permission check (`ui.require`).

---

## 9. Procedure for a port

1. **Inventory** the source: list templates, template parts, `functions.php` / main plugin file hooks, shortcodes,
   options and settings pages, custom tables, enqueued assets, AJAX/REST handlers, cron jobs.
2. **Drop** what DotCF or DotCFPress already does (§1): SEO meta, sitemaps, image optimisation, SMTP, security
   headers, caching, contact forms, redirects, share buttons, reading time, breadcrumbs. List each dropped feature in
   the report.
3. **Map** the rest with the tables in §3.3, §4.3 and §5. When something has no equivalent, say so and propose the
   nearest DotCFPress approach rather than inventing core changes.
4. **Write** the theme or plugin folder: JSON manifest, components, templates, assets. Copy CSS largely as is, but
   replace WordPress class names that depended on core markup (`.wp-block-*`, `.alignwide`, …) with the markup
   DotCFPress produces (`.dp-image`, `.align-wide`, `.dp-gallery`, `.dp-form`, `.entry-content`, `.pagination`).
   Keep the original's look.
5. **Check**: every template `<cfoutput>` block balanced; no `#` left unescaped in literal text; every variable output
   escaped; components compile (`extends="core.ThemeBase"` / `"core.PluginBase"`); manifests are valid JSON; no files
   outside the theme or plugin folder are changed.
6. **Report**: what was ported, what was dropped and why (handled by DotCF or DotCFPress), what needs the site owner
   (writable folders, theme settings to fill, menus to assign), and anything left undone.

Cron jobs (`wp_schedule_event`) become a DotCF scheduled task for the site (DotCF, Sites, the site, Scheduled tasks)
calling a URL the plugin answers through `template_redirect` with a secret token in the query. Say so in the report.
Don't create the task.
