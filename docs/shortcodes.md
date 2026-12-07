<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Shortcodes

# Shortcodes

Shortcodes are words in square brackets that a page turns into something when it is shown: a form, a gallery, the
latest posts. They work in the text of posts, pages and projects: in the classic editor, and in the page builder's
HTML element. The classic editor's **Insert…** menu writes the common ones; the page builder writes them itself for
its listings, forms, galleries, videos and contents.

Attributes go in quotes: `[posts count="3" category="news"]`. A shortcode with content has an end:
`[button url="/contact/"]Get in touch[/button]`.

## Built in

| Shortcode | Shows | Attributes |
|---|---|---|
| `[form slug="contact"]` | A form from [Forms](forms.md) | `slug` |
| `[button url="/contact/" style="primary"]Get in touch[/button]` | A button | `url`; `style`: `primary` (at first) or `outline` |
| `[image id="4" size="960" align="center" caption="…"]` | An image from the library, with its caption | `id`; `size` (the width it is shown at, in pixels); `align`: `left`, `right`, `center`, `wide`, `full`; `caption` (empty: the image's own) |
| `[gallery ids="4,5,6" columns="3"]` | Images in a grid, each linked to its image file, with captions | `ids`; `columns`, 1 to 6 |
| `[youtube id="…" title="…"]` | A YouTube video, from `youtube-nocookie.com`, loaded when it comes into view | `id`; `title` for screen readers |
| `[toc]` | Links to the page's headings | `title`: its label, "Contents" at first |
| `[posts count="3" category="news"]` | A list of the latest posts' titles | `count`, 1 to 20; `category`: its address part |
| `[blog layout="boxes" columns="3" count="6" category="news"]` | The latest posts with images and excerpts | `layout`: `boxes`, `masonry`, `list`, `minimal`; `columns`, 1 to 4; `count`, 1 to 30; `category`; `excerpt`, `image`, `date`: `yes` or `no`; `more`: the link's words, "Read more" at first |
| `[portfolio columns="3" count="9" filter="yes"]` | Portfolio projects | `type`: `standard`, `gallery`, `masonry`, `pinterest`, `list`, `featured`, `carousel`; `columns`, 1 to 6; `category` and `tag`: portfolio category and tag address parts, comma separated; `filter`: `yes` for filter buttons; `count`; `show` and `more="yes"`: how many show before a **Load more** button; `ratio`: `square`, `landscape`, `portrait`, `original`; `gap`: `none`, `small`, `normal`, `large`; `order`: `menu`, `date`, `title`, `random`; `hover`: `zoom`, `overlay`, `outline`; `details`: `category`, `excerpt`, `none`; `title`: a heading above |
| `[testimonials count="6" layout="slider"]` | Testimonials | `layout`: `slider`, `grid`, `list`; `category` (a testimonial category); `count`, 1 to 100; `columns`, 1 to 4; `order`; `autoplay`: seconds before the next slide; `title` |

Everything a listing shows is in the page without JavaScript; the site's small script adds the filter buttons, **Load
more** and sliding.

## From plugins and themes

| | |
|---|---|
| `[callout type="tip" title="…"]…[/callout]` | [Reading progress and callouts](reading-progress.md) |
| `[sr_contact_band]`, `[sr_contact_card]`, `[sr_contact_details]`, `[sr_phone]`, `[sr_email]`, `[sr_address]`, `[sr_hours]`, `[sr_areas]`, `[sr_icon]` | The [Showroom](showroom.md) theme, while it is active |

A shortcode nobody knows is shown as written.

← [GrandRanker feed importer](grandranker.md) · [Contents](README.md) · [The site's addresses](site-addresses.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
