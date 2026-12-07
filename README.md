<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

# DotCFPress

[![License: GPL v2](https://img.shields.io/badge/license-GPL--2.0-blue)](LICENSE)

DotCFPress is a CMS (content management system) for websites and blogs, written in CFML. It runs on the DotCF server
and works much like WordPress, with pages, posts, themes, plugins, menus and a drag-and-drop page builder. Search
engine optimization, WebP images, forms and spam protection are built in, so none of them needs a plugin. An AI
writer can use your own Anthropic, OpenAI or compatible model. It can also import a whole WordPress site.

It keeps everything in the site's database (SQLite, or MySQL and MariaDB). Public pages set no cookies, and nothing is sent anywhere unless you connect an AI model.

![The front page, Showroom theme](docs/front.png)

**[The manual](docs/README.md)** goes through every window, with what each part does and how to use it.

The pictures are of made-up sample data. ACME Co. is a fictional renovation company in Anytown, and the photos are
drawings.

## A tour

### The site

![A project](docs/project.png)

A portfolio project in the Showroom theme. The breadcrumbs come from its category, the details bar comes from the project's own fields, and a "Like this project?" box ends the page. Projects also have a photo gallery, a before and after slider, and links to the previous and next projects.

![A blog post](docs/post.png)

A post, with its category, date and reading time. Every page carries:
- its title and description;
- an Open Graph and X card;
- schema.org structured data (BlogPosting, BreadcrumbList, WebSite with its search, Organization, FAQPage);
- a canonical address.

All of it comes from the post itself, with no SEO plugin.

### The dashboard

![The dashboard](docs/dashboard.png)

The counts, then the published pages that need work, worst first. A page is listed when its SEO score is under your target or its reading grade is above your site's. The SEO score is the editor's own checklist, kept with each post. **Improve** opens the page in the editor.

### Writing

![The classic editor](docs/editor.png)

The classic editor: headings, lists, links, images and shortcodes, with the reading measures beside the text. These are word count, reading time, and reading level and grade.

![The page builder](docs/builder.png)

The page builder lays a page out as sections of columns of elements. Elements are dragged in, moved and duplicated, and text is edited where it is. Clicking an element opens its settings in the sidebar, as the Feature element here shows. There are more than 30 elements, for example:
- headings, text and images;
- buttons, cards, calls to action and statistics;
- sliders, tabs, accordions, pricing tables and team members;
- maps and forms;
- the latest posts, portfolio grids with filters, and testimonials.

The layout is saved with the page and written out as plain HTML. Pages written in either editor can be switched to the other.

### The rest of the administration

![Menus](docs/menus.png)

Menus are built by dragging. Drag an item under another to make a drop-down. The theme says which menus it has: here, the main menu and three footer columns.

![Media](docs/media.png)

Uploaded images become WebP in every width the pages need, with a fallback, and their camera data is removed. SVG drawings stay drawings, made safe, and GIFs and PDFs are kept as they are. Each file is named as it is uploaded, and can copy another image's details. Pages get `<picture>` with `srcset` and the image's alt text.

Each item says how many places use it. **Where it is used** lists them, and **Swap image…** puts another image in its place on one of them. Renaming a file updates every page that shows it and redirects its old address. **Not used yet** finds what nothing uses. With an AI model connected, **Image SEO** looks at each image. It fills in what's missing (alt text, title, caption, description and tags) and can write the same into the files as XMP.

![Themes](docs/appearance.png)

Themes are switched and set up in Appearance. A theme can have its own settings: here the Showroom theme's business details, photo headers, mega menu and contact band.

## What's built in

| | |
|---|---|
| **Content** | Posts, pages, portfolio projects and testimonials, plus categories, tags, and portfolio categories and tags. Plugins and themes can add their own content types. Drafts and scheduled posts, and **Duplicate** in every list. When an address changes, the old one redirects to the new, and you can add redirects of your own |
| **SEO** | Titles and descriptions, a focus keyword with an SEO score, and Open Graph and X cards. Schema.org data, breadcrumbs, canonical addresses and `noindex` where it belongs. Every listing (categories, tags, portfolio categories and tags) has its own title, description and canonical address. `sitemap.xml` split by type, `robots.txt` (with a switch that blocks AI crawlers), `llms.txt`, an RSS feed, and a `Link` header that points agents to them |
| **Images** | WebP in five widths plus a fallback, and `<picture>` with `srcset` and `sizes`. SVG, GIF and PDF files too. Where each item is used, swapping one image for another, and renaming files with redirects |
| **Forms** | A form designer, stored entries, mail to you and a confirmation to the sender, and a honeypot and time check against spam. A `[form]` shortcode or page-builder element places a form |
| **Reading** | Words, reading time, and reading level and grade for every post, measured when it's saved |
| **AI** (optional) | One connection in Settings: Anthropic (Claude), OpenAI or any OpenAI-compatible server. It powers the AI writer (a draft post from a topic, web pages you point it at and your notes), the reading analysis of a post, and Image SEO |
| **People** | Admins, editors and authors. Sign-in is by user name, with two-step sign-in (an authenticator app) and recovery codes |
| **Shortcodes** | `[button]`, `[gallery]`, `[image]`, `[youtube]`, `[toc]`, `[posts]`, `[portfolio]`, `[testimonials]`, `[blog]`, `[form]`, plus a theme's and plugins' own |
| **Moving from WordPress** | An import from a database dump (`.sql`) and the `wp-content` folder. It brings in images, categories and tags, posts and pages, and portfolio projects and testimonials. WPBakery layouts become page-builder layouts, and it also brings Slider Revolution sliders, Contact Form 7 forms, the menu, Yoast titles and descriptions, and the old addresses as redirects. It can run again: what it brought in before is updated, not doubled |

### Themes

| Theme | |
|---|---|
| **Aurora** | The default: clean, fast and readable, light and dark |
| **Classic** | Image-led, for designers, builders and studios: light uppercase headings, gold accents, project grids, split project pages and a full-screen menu |
| **Showroom** | For a business with a showroom and a portfolio. It has a dark gold header with a Services mega menu and a search button (or the `/` key) that opens a search box over the page. Photo headers for service and town pages, project pages with a photo viewer and a before and after slider, portfolio tag pages, and a contact band |

### Plugins

| Plugin | |
|---|---|
| **Reading progress and callouts** | A reading bar on posts and a `[callout]` shortcode. It is also the example plugin to start from: an action, a filter, a shortcode and settings |
| **Markdown for AI agents** | Pages answer in Markdown when a client asks for `text/markdown` |
| **Lead webhook** | An address that lead forms (Google Ads, Facebook, landing page tools) post to. Each lead is mailed and kept with a form's entries |
| **GrandRanker feed importer** | Brings a GrandRanker RSS feed's articles in as posts, every hour or day |

## Using it

DotCFPress is a folder of CFML. Make it a site in DotCF:

1. Put this repository's files in a folder, and add a site for it in the DotCF administrator (**Sites**).
2. Add a database under **Servers**, the site's server, **Databases**. SQLite needs only a file name. MySQL and MariaDB need the host, database, user and password. Then tick it under **Sites**, the site, **Databases**, and make it the site's default database.
3. Under **URL rewrite**, add the **Front controller** preset: anything that isn't a file or a folder goes to `/index.cfm`.
4. Under **Security**, **Writable**, add `uploads`. The rest of the site stays read-only.
5. Optional: limit `/dp-admin/` to your own addresses with an IP-restricted folder, and set up **Mail** so forms can send.
6. Open `/dp-admin/` and choose a user name and password. Everything else waits for **Settings** and **Your profile**: the site's name, your email, and two-step sign-in.

Setup creates a post, an About page, a Contact page with a form, and a menu, so there is something to look at.

### Writing themes and plugins

A theme is a folder in `themes/`:
- `theme.json` for its name, menus, page templates and settings;
- templates (`index.cfm`, `single.cfm`, `page.cfm` and the rest, in a template hierarchy like WordPress's);
- an optional `Theme.cfc` for its hooks and shortcodes.

A plugin is a folder in `plugins/` with `plugin.json` and `Plugin.cfc`. Plugins use actions, filters and shortcodes, much as in WordPress.

[`instructions.md`](instructions.md) is the full guide, written for porting a WordPress theme or plugin. It covers what not to port because it's built in, the files, the template API, the hooks, the data, and converting PHP to CFML.

| Folder | What's in it |
|---|---|
| [`core`](core) | DotCFPress itself: content, the router, SEO, media, forms, the page builder, themes, plugins, users, AI, the WordPress import |
| [`dp-admin`](dp-admin) | the administration |
| [`themes`](themes) | Aurora, Classic and Showroom |
| [`plugins`](plugins) | the four plugins |
| [`index.cfm`](index.cfm), [`Application.cfc`](Application.cfc) | every public page goes through `index.cfm`. Only the administration has sessions |
| `uploads` | what the site uploads (kept out of the repository) |

## Your data

Everything is in the site's own database and its `uploads` folder. Public pages set no cookies. Sessions exist only under `/dp-admin/`.

DotCFPress sends nothing anywhere by itself. The exceptions are the ones you set up:
- the AI model you connect, which is sent what you ask it to work on;
- the reference pages you give the AI writer, which the server fetches;
- mail, through the site's DotCF mail settings;
- a plugin you turn on that fetches a feed.

## Strongthium open-source tools

The other free, MIT-licensed tools from Strongthium Labs, each built by GitHub Actions from its source at [github.com/strongthium](https://github.com/strongthium):

<table>
  <tr>
    <td width="64" align="center" valign="top">
      <a href="https://github.com/strongthium/emudhra-security-patch"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/certificate.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/certificate.svg" width="48" height="48" alt="Strongthium eMudhra Security Patch icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://github.com/strongthium/emudhra-security-patch"><b>Strongthium eMudhra Security Patch</b></a><br>
      <sub><b>Certificate trust-store patch for Windows and Linux.</b> Finds eMudhra's G3B and G3C intermediate CAs, and the roots above them, and distrusts them.</sub>
    </td>
    <td width="64" align="center" valign="top">
      <a href="https://github.com/strongthium/folder-size"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/treemap.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/treemap.svg" width="48" height="48" alt="Strongthium Folder Size icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://github.com/strongthium/folder-size"><b>Strongthium Folder Size</b></a><br>
      <sub><b>Fast disk space analyzer for Windows.</b> Every folder added up, largest first, as a tree, a treemap, the largest files and the space by type.</sub>
    </td>
  </tr>
  <tr>
    <td width="64" align="center" valign="top">
      <a href="https://github.com/strongthium/health-reminder"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/pill.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/pill.svg" width="48" height="48" alt="Strongthium Health Reminder icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://github.com/strongthium/health-reminder"><b>Strongthium Health Reminder</b></a><br>
      <sub><b>Medication reminder, pill identifier and meal planner for Windows.</b> Insistent reminders of pills, meals and water, with a picture of the very pill to take.</sub>
    </td>
    <td width="64" align="center" valign="top">
      <a href="https://github.com/strongthium/host-dossier"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/dossier.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/dossier.svg" width="48" height="48" alt="Strongthium Host Dossier icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://github.com/strongthium/host-dossier"><b>Strongthium Host Dossier</b></a><br>
      <sub><b>Domain and IP lookup tool for Windows and Linux.</b> WHOIS, DNS, TLS, open ports and every mail record of a domain or an address, in one report.</sub>
    </td>
  </tr>
  <tr>
    <td width="64" align="center" valign="top">
      <a href="https://github.com/strongthium/music-id"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/music.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/music.svg" width="48" height="48" alt="Strongthium Music ID icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://github.com/strongthium/music-id"><b>Strongthium Music ID</b></a><br>
      <sub><b>Song identification server for Linux and Windows.</b> A song found by its fingerprint or its names, from MusicBrainz and AcoustID data kept on your own machine.</sub>
    </td>
    <td width="64" align="center" valign="top">
      <a href="https://github.com/strongthium/outbound-watch"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/outbound.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/outbound.svg" width="48" height="48" alt="Strongthium Outbound Watch icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://github.com/strongthium/outbound-watch"><b>Strongthium Outbound Watch</b></a><br>
      <sub><b>Outbound connection monitor for Windows.</b> Where every program on your PC connects to, live and as history, and a warning when one goes somewhere new.</sub>
    </td>
  </tr>
  <tr>
    <td width="64" align="center" valign="top">
      <a href="https://github.com/strongthium/raw-convert"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/camera.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/camera.svg" width="48" height="48" alt="Strongthium RAW Convert icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://github.com/strongthium/raw-convert"><b>Strongthium RAW Convert</b></a><br>
      <sub><b>Batch CR2 to PNG and TIFF converter for Windows.</b> Folders of Canon RAW photos made lossless PNG or TIFF at full size, with the date, camera and GPS kept.</sub>
    </td>
    <td width="64" align="center" valign="top">
      <a href="https://github.com/strongthium/video-dispatch"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/video.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/video.svg" width="48" height="48" alt="Strongthium Video Dispatch icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://github.com/strongthium/video-dispatch"><b>Strongthium Video Dispatch</b></a><br>
      <sub><b>TikTok and YouTube uploader and video editor for Windows.</b> One video queued to TikTok, YouTube and Shorts, cut and trimmed with Windows' own tools.</sub>
    </td>
  </tr>
  <tr>
    <td width="64" align="center" valign="top">
      <a href="https://github.com/strongthium/webdav-server"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/webdav.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/webdav.svg" width="48" height="48" alt="Strongthium WebDAV Server icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://github.com/strongthium/webdav-server"><b>Strongthium WebDAV Server</b></a><br>
      <sub><b>Self-hosted WebDAV server for Linux and Windows.</b> Files by user or by path, Nextcloud-compatible, with bans and IP, ASN and country whitelists.</sub>
    </td>
    <td width="64" align="center" valign="top">
      <a href="https://github.com/strongthium/word-link"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/link.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/link.svg" width="48" height="48" alt="Strongthium Word Link icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://github.com/strongthium/word-link"><b>Strongthium Word Link</b></a><br>
      <sub><b>Clue finder for word-association party games, for Windows.</b> The board by colour in, a one-word clue out: the word that links the most of yours and keeps clear of the rest.</sub>
    </td>
  </tr>
</table>

## More from Strongthium

Strongthium Labs also makes software for running your own servers and Windows PCs, for talking to your customers, and for billing your hours, at [strongthium.com](https://strongthium.com):

<table>
  <tr>
    <td width="64" align="center" valign="top">
      <a href="https://strongthium.com/linux-server-firewall"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/guard.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/guard.svg" width="48" height="48" alt="Strongthium Guard icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://strongthium.com/linux-server-firewall"><b>Strongthium Guard</b></a><br>
      <sub><b>Linux server firewall.</b> Locks down your Linux servers, reads their logs and shuts out whoever attacks them, within seconds.</sub>
    </td>
    <td width="64" align="center" valign="top">
      <a href="https://strongthium.com/self-hosted-mail-server"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/mail.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/mail.svg" width="48" height="48" alt="Strongthium Mail icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://strongthium.com/self-hosted-mail-server"><b>Strongthium Mail</b></a><br>
      <sub><b>Self-hosted mail server for Linux and Windows.</b> Receives, checks and sends your mail, and tells you exactly why it refused what it refused.</sub>
    </td>
  </tr>
  <tr>
    <td width="64" align="center" valign="top">
      <a href="https://strongthium.com/self-hosted-live-chat"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/chat.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/chat.svg" width="48" height="48" alt="Strongthium Chat icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://strongthium.com/self-hosted-live-chat"><b>Strongthium Chat</b></a><br>
      <sub><b>Self-hosted live chat for Linux and Windows.</b> A chat on your websites and text messages in one inbox, answered from Windows or a browser.</sub>
    </td>
    <td width="64" align="center" valign="top">
      <a href="https://strongthium.com/windows-ssh-client"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/remote.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/remote.svg" width="48" height="48" alt="Strongthium Remote icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://strongthium.com/windows-ssh-client"><b>Strongthium Remote</b></a><br>
      <sub><b>Windows SSH client.</b> SSH terminal, file manager, editor, server task manager, database client and remote desktop in tabs, in one program.</sub>
    </td>
  </tr>
  <tr>
    <td width="64" align="center" valign="top">
      <a href="https://strongthium.com/twilio-sms-desktop-app"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/sms.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/sms.svg" width="48" height="48" alt="Strongthium SMS icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://strongthium.com/twilio-sms-desktop-app"><b>Strongthium SMS</b></a><br>
      <sub><b>Twilio text messages for Windows.</b> Sends and receives your own Twilio account's texts from Windows, and blocks senders by number or by country.</sub>
    </td>
    <td width="64" align="center" valign="top">
      <a href="https://strongthium.com/time-tracking-invoicing-software"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/work.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/work.svg" width="48" height="48" alt="Strongthium Work icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://strongthium.com/time-tracking-invoicing-software"><b>Strongthium Work</b></a><br>
      <sub><b>Time tracking and invoicing for Windows.</b> Logs the hours you work for each client, and turns them into invoices e-mailed as PDF, alone or with a team.</sub>
    </td>
  </tr>
  <tr>
    <td width="64" align="center" valign="top">
      <a href="https://strongthium.com/windows-registry-editor"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/registry.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/registry.svg" width="48" height="48" alt="Strongthium Registry icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://strongthium.com/windows-registry-editor"><b>Strongthium Registry</b></a><br>
      <sub><b>Windows registry editor.</b> Shows what each key and value means, finds any key in seconds, and backs up every change before it's made.</sub>
    </td>
    <td width="64" align="center" valign="top">
      <a href="https://strongthium.com/cfml-server"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/dotcf.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/dotcf.svg" width="48" height="48" alt="Strongthium DotCF icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://strongthium.com/cfml-server"><b>Strongthium DotCF</b></a><br>
      <sub><b>CFML server for Windows and Linux.</b> Runs applications written for Adobe ColdFusion and Lucee on .NET, web server and all, in one program.</sub>
    </td>
  </tr>
  <tr>
    <td width="64" align="center" valign="top">
      <a href="https://strongthium.com/video-conferencing-dial-up-modem"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/dark/convey.svg"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/icons/light/convey.svg" width="48" height="48" alt="Strongthium Convey icon"></picture></a>
    </td>
    <td valign="top">
      <a href="https://strongthium.com/video-conferencing-dial-up-modem"><b>Strongthium Convey</b></a><br>
      <sub><b>Video conferencing for Windows.</b> Video, sound and text chat between Windows PCs, over the Internet, a dial-up modem or a cable.</sub>
    </td>
    <td></td>
    <td></td>
  </tr>
</table>

## License

GNU General Public License, version 2, see [LICENSE](LICENSE). The same license as WordPress, whose ideas DotCFPress follows.
