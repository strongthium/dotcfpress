<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Settings

# Settings

The site's settings, in tabs. Each tab has its own **Save**; **Saved.** says it worked, and a value that can't be used
says why at the top. Only admins can open Settings.

## General

| | |
|---|---|
| **Site title**, **Tagline** | Shown by the theme, in titles, the feed and llms.txt |
| **Site address** | The scheme and host only, such as `https://example.com`. Used in sitemaps, feeds, canonical links and shares. Empty: the address each request came to |
| **Language** | `en`, `en-GB`, `fr`, `de`… |
| **Date format** | November 7, 2026; 7 November 2026; 2026-11-07; Nov 7, 2026 |
| **Home page shows** | **The latest posts**, or **A page**: then **Home page** is that page and **Posts page** is where the posts are listed |
| **Posts per page** | In listings |
| **Post addresses** | `/sample-post/`, `/2026/11/sample-post/`, `/blog/sample-post/` or `/news/sample-post/` (the category). Changing it redirects the old addresses of published posts, with automatic redirects on (SEO) |
| **Pretty links** | **Automatic** (on once a rewritten request arrives), **On**, or **Off** (`/index.cfm/…`). Pretty links need the site's URL rewrite in DotCF switched on, with the Front controller rule |
| **Logo** | Shown by the theme in place of the title |
| **Site icon** | The browser tab's icon. Square, at least 512 pixels |

## Writing

| | |
|---|---|
| **Reading level and time** | **Measured by DotCFPress (readability formulas)**, or **Asked of the AI (Settings, AI)**. DotCFPress always measures; with the AI, an editor can also ask for a fuller analysis from the post |
| **Analyse posts with the AI when they are published** | With the AI chosen above: the analysis runs when an item is first published |
| **Reading speed** | Words per minute: 238 is the average adult's |
| **Pages that need SEO work score under** | Out of 100. What the Dashboard's **Needs attention** lists. 70 at first |
| **Pages too hard to read are above grade** | The school grade a text reads at. Around 8 suits most visitors of a business site. 10 at first |
| **RSS feed at /feed/** | On at first |
| **Items** | In the feed. 20 at first |
| **Full text in the feed (else excerpts)** | |

The level is worked out from the Flesch reading ease and Flesch-Kincaid grade, without any outside service, and named
from Beginner to Expert.

## SEO

| | |
|---|---|
| **Title of pages** | `{title} {sep} {site}` at first. `{title}`, `{site}`, `{sep}` and `{tagline}` are filled in |
| **Title of the home page** | `{site} {sep} {tagline}` at first |
| **Separator** | `–` at first |
| **Home page description** | 120 to 155 characters. Empty: the tagline |
| **Keep search results out of search engines** | On at first |
| **Keep category and tag pages (and portfolio ones) out of search engines** | Off at first |
| **Keep author pages out of search engines** | On at first: they repeat the blog when one person writes it |
| **Breadcrumbs in structured data** | On at first |
| **Redirect a published page's old address when it changes** | On at first |
| **Who publishes the site**: **Kind**, **Name** | Organization or Person, and its name (empty: the site title). It goes into the site's structured data |
| **Logo for search engines** | Empty: the site logo |
| **Default share image** | For pages without a featured image. 1200×630 is ideal |
| **Verification**: **Google Search Console**, **Bing Webmaster Tools**, **Yandex**, **Pinterest** | The content of each one's verification meta tag |

Every page then gets its title and description, a canonical address, Open Graph and X card tags, and schema.org data
(BlogPosting, BreadcrumbList, WebSite with its search, Organization, FAQPage where a page has a FAQ), with no plugin.
A page marked noindex, a search, and anything kept out above get `noindex, follow`.

## Social

The site's profiles, each an address starting with `https://`: **X (Twitter)**, **Facebook**, **Instagram**,
**Threads**, **LinkedIn**, **YouTube**, **TikTok**, **Pinterest**, **Bluesky**, **Mastodon**, **GitHub**, **Reddit**,
**Discord**, **Twitch**, **WhatsApp**, **Telegram**. Each adds what its network reads from pages (X's `twitter:site`,
Mastodon's `fediverse:creator` and `rel=me`, Facebook's `article:publisher`) and goes into the structured data as
`sameAs`. Every page has Open Graph and X card tags either way.

| | |
|---|---|
| **X handle** | `@yourname`. Empty: taken from the X profile |
| **Facebook app ID** | |
| **Share links on posts** | X, Facebook, LinkedIn, Bluesky, Threads, Reddit, Pinterest, WhatsApp, Telegram, Email. Those ticked are the links themes show under posts. X, Facebook, LinkedIn, Bluesky, Reddit and Email at first |

## Robots & sitemaps

| | |
|---|---|
| **robots.txt** | Served at `/robots.txt`, as written. At first it keeps robots out of `/dp-admin/` and search results. **View** opens it |
| **Add the sitemap's address to robots.txt** | On at first |
| **Ask AI training crawlers to stay away** | Adds a `Disallow: /` for each of the **AI crawlers** below. Off at first |
| **AI crawlers** | User agents, comma separated: GPTBot, ChatGPT-User, ClaudeBot, Claude-Web, anthropic-ai, CCBot, Google-Extended, PerplexityBot, Bytespider, Applebot-Extended and meta-externalagent at first |
| **llms.txt: a summary of the site for language models** | At `/llms.txt`: the site's title and tagline, and its pages and articles with a line on each. On at first |
| **XML sitemaps at /sitemap.xml** | On at first |
| **Posts**, **Pages**, **Categories**, **Tags**, **Images of each page** | What the sitemaps list. All but tags at first. Projects and portfolio categories and tags get sitemaps of their own |

Pages marked noindex, or with another canonical address, are left out of the sitemaps. A sitemap with nothing to list
is left out of the index. Each sitemap file holds up to 1,000 addresses.

## Media

| | |
|---|---|
| **Widths made of each image** | Pixels: `320, 640, 960, 1280, 1920` at first. Browsers pick the smallest that is sharp on their screen |
| **Largest width kept** | 2560 at first |
| **Quality** | 80 at first: visually lossless for most photos |
| **Fallback format** | **Automatic (JPEG for photos, PNG otherwise)**, **JPEG** or **PNG**: for the few browsers without WebP, and for social networks |
| **Largest upload** | MB, 20 at first. DotCF's site settings may set a lower limit for requests |
| **Keep the uploaded original too** | Off at first |
| **Describe and tag new images with the AI** | On at first; works once a model is connected |

The widths apply to images uploaded after the change.

## AI

One connection, used everywhere DotCFPress uses AI: image descriptions and tags, [Image SEO](image-seo.md), content
analysis, SEO suggestions and the [AI writer](ai-writer.md). It is optional; without it, nothing is sent anywhere.

| | |
|---|---|
| **Provider** | **None**, **Anthropic (Claude)**, **OpenAI**, or **OpenAI-compatible server** |
| **API key** | Your own key from the provider, stored in the site's database. Once saved it shows only its last 4 characters; type to replace it. **Remove the saved key** clears it |
| **Base URL** | For an OpenAI-compatible server (a local model server, a gateway), such as `https://api.example.com/v1`. Empty for Anthropic and OpenAI |
| **Model** | Anthropic: empty uses `claude-opus-5-5` |
| **Vision model** | For image descriptions. Empty: the same model |
| **Effort** | **Low (fast, cheaper)**, **Medium** or **High (most thorough)**: for the writer. Analysis and descriptions use low |
| **Time limit** | Seconds per request, 180 at first |
| **Test the connection** | Sends a short request and says which model answered. Save first if you changed something |

Under them: how many requests have been made, and the tokens sent and received.

## Mail

Mail goes out through the mail server set for the site's server in DotCF (**Servers**, the server, **Mail**). DotCFPress
only sets the sender.

| | |
|---|---|
| **Sender address** | Such as `no-reply@your-domain` |
| **Sender name** | Empty: the site title |
| **Form submissions per address per hour** | 10 at first ([Forms](forms.md)) |
| **Send a test to** your email | Sends "Mail from DotCFPress works." to the email in Your profile, and says whether it went |

## Redirects

Addresses that moved. DotCFPress adds one itself when a published page's address changes, and when a media file is
renamed.

| | |
|---|---|
| **From** | The old address, such as `/old-page/` |
| **To** | `/new-page/` or `https://…` |
| **Kind** | **301 Moved for good**, **302 Moved for now**, **308 Moved for good (keeps the method)** |
| **Add redirect** | |

The list below shows each redirect, its kind, how many times it was **Used**, and **Delete**.

## Code

Tags for every public page, as you write them: analytics, ads conversion tags, site verification, a chat widget. Only
administrators see this; check what you paste here.

| | |
|---|---|
| **In the head** | Before `</head>` |
| **Before the end of the page** | Before `</body>`: chat widgets, conversion events |
| **Portfolio addresses**: **Projects**, **Portfolio categories**, **Portfolio tags** | The first part of their addresses: `portfolio-item`, `portfolio-category` and `portfolio-tag` at first (`/portfolio-item/a-project/`) |

← [Users](users.md) · [Contents](README.md) · [Import from WordPress](import.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
