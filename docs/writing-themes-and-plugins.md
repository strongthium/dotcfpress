<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Writing themes and plugins

# Writing themes and plugins

Themes and plugins change how the site looks and what it does without changing DotCFPress itself. This page is the
short version; [`instructions.md`](../instructions.md) is the full guide, written for porting a WordPress theme or
plugin: what not to port because it is built in, the files, the template API, the hooks, the data, and converting PHP
to CFML.

## A theme

A folder in `themes/`, its name lower-case letters, digits, `-` and `_`:

| File | |
|---|---|
| `theme.json` | Its name, version, description, author, its **menus** (`"primary": "Main menu"`), its page **templates** (`{ "file": "page-full.cfm", "label": "Full width" }`), project **layouts**, and its **settings** |
| `layout.cfm` | Optional: the page around every template. It places the template with `#dp.body()#` |
| `index.cfm` | Needed: the fallback for every kind of page |
| `single.cfm`, `page.cfm`, `front-page.cfm`, `home.cfm`, `archive.cfm`, `category.cfm`, `tag.cfm`, `author.cfm`, `search.cfm`, `404.cfm`, `error.cfm`… | Optional templates, chosen like WordPress's template hierarchy. A project uses `single-portfolio.cfm`, a portfolio category `taxonomy-portfolio-category.cfm`, the project listing `archive-portfolio.cfm` |
| `partials/` | Parts the templates share, shown with `dp.partial("name", {…})` |
| `Theme.cfc` | Optional: extends `core.ThemeBase` and registers the theme's hooks and shortcodes |
| `assets/` | CSS, scripts, fonts, images |
| `screenshot.webp` or `.png` | Shown in [Appearance](appearance.md) |

A setting is `{ "id", "label", "type", "default", "help", "group" }`, its type one of `text`, `textarea`, `color`,
`bool`, `number`, `select` (with `options`), `media` or `page`. Settings appear in Appearance, **Customize**, grouped
by `group`, and templates read them with `dp.setting("id")`.

Inside templates, `dp` is the template API: `dp.head()`, `dp.menu("primary")`, `dp.posts()`, `dp.title()`,
`dp.content()`, `dp.featuredImage()`, `dp.breadcrumbs()`, `dp.share()` and the rest. `dp.head()` writes the title,
meta description, canonical address, Open Graph and X cards and structured data, so a theme never does.

## A plugin

A folder in `plugins/`:

| File | |
|---|---|
| `plugin.json` | Its name, version, description (and any folder it needs to write), author, **settings** (as a theme's), and an optional **admin** page |
| `Plugin.cfc` | Extends `core.PluginBase`. `register(hooks)` adds its actions, filters and shortcodes; `activate()` and `deactivate()` run when it is switched on and off |
| `admin.cfm` | Optional: its own page under its settings in [Plugins](plugins.md) |

The [Reading progress and callouts](reading-progress.md) plugin is the example to start from.

## Hooks

Actions run at a point; filters change a value on its way through; shortcodes are `[tag]` in content. Each is a
component and the name of one of its public methods:

```
hooks.addAction("head", this, "printStyles");
hooks.addFilter("the_content", this, "addBox", 20);
hooks.addShortcode("box", this, "box");
```

| | |
|---|---|
| **Actions** | `init`, `template_redirect`, `head`, `footer`, `before_content` and `after_content` (Aurora), `post_saved`, `post_deleted`, `post_duplicated`, `media_uploaded`, `form_submitted` |
| **Filters** | `the_content`, `the_title`, `the_excerpt`, `document_title`, `head_tags`, `og_tags`, `body_class`, `menu_items`, `blocks_html`, `block_<type>` (a page builder element's HTML), `robots_txt`, `llms_txt`, `sitemap_entries`, `seo_analysis`, `form_fields`, `form_validate` |

A plugin that needs an address of its own listens to `template_redirect`, as the [Lead webhook](lead-webhook.md) and
[Markdown for AI agents](markdown-agents.md) plugins do. Only `/index.cfm` and the administration's pages can be
requested; theme and plugin files can't be opened directly.

## What DotCF and DotCFPress already do

Don't write a theme or plugin for SEO tags, sitemaps, image optimization, forms, redirects, share buttons, reading
time, breadcrumbs, SMTP, security headers or caching: DotCFPress or the site's DotCF settings already do them. The site's
one AI connection is used through `app.llm`; a plugin never asks for a key of its own.

After a theme's or plugin's `.cfc` changes, DotCFPress starts afresh within 5 seconds.

← [The site's addresses](site-addresses.md) · [Contents](README.md) · [Your data](your-data.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
