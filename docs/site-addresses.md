<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › The site's addresses

# The site's addresses

Every public page goes through `/index.cfm`. With the site's Front controller rewrite rule in DotCF, addresses are
pretty (`/hello-world/`); without it they are `/index.cfm/hello-world/`, and robots.txt and the sitemap aren't at the
site's root. **Pretty links** in [Settings](settings.md), **General**, is **Automatic** at first: on once a rewritten
request arrives.

## Pages

| Address | |
|---|---|
| `/` | The latest posts, or the page chosen in Settings, General, **Home page shows** |
| `/about/`, `/services/kitchens/` | A page, under its parents |
| `/hello-world/` | A post, in the form chosen in Settings, General, **Post addresses** (also `/2026/11/hello-world/`, `/blog/hello-world/`, `/news/hello-world/`). A post asked for at another of these forms is sent to its own (301) |
| `/portfolio-item/a-project/` | A project. `/portfolio-item/` lists every project |
| `/category/news/`, `/tag/welcome/` | A category's or tag's posts |
| `/portfolio-category/kitchens/`, `/portfolio-tag/painted/` | A portfolio category's or tag's projects |
| `/author/alex/` | A person's posts |
| `/?s=kitchen` or `/search/kitchen/` | Search results |
| `…/page/2/` | The next page of any listing |

The first parts of the portfolio addresses are set in Settings, **Code**. An address that isn't anything gets the
theme's 404 page, unless a [redirect](settings.md#redirects) sends it elsewhere.

## For machines

| Address | | Switched in |
|---|---|---|
| `/robots.txt` | The text in Settings, plus the AI crawlers asked to stay away and the sitemap's address, when chosen | Settings, **Robots & sitemaps** |
| `/sitemap.xml` | The sitemap index: `sitemap-posts.xml`, `sitemap-pages.xml`, `sitemap-categories.xml`, `sitemap-tags.xml`, `sitemap-portfolio.xml`, `sitemap-portfolio-category.xml`… Each file holds up to 1,000 addresses (`sitemap-posts-2.xml` the next), with when each page last changed and its images | Settings, **Robots & sitemaps** |
| `/llms.txt` | A summary of the site for language models: its title and tagline, then up to 50 pages and 50 articles, each with a line | Settings, **Robots & sitemaps** |
| `/feed/` (also `/rss`, `/feed.xml`) | The RSS feed of the latest posts | Settings, **Writing** |
| `/.well-known/api-catalog` | Served from the site's own file of that name, when it has one | |

Every page also sends a `Link` header naming the API catalog (when there is one), the sitemap, the feed and llms.txt,
so agents can find them without reading the page. An address switched off in Settings answers as not found.

`/dp-admin/` is the administration; it is never a page of the site, and it tells search engines not to index it.

← [Shortcodes](shortcodes.md) · [Contents](README.md) · [Writing themes and plugins](writing-themes-and-plugins.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
