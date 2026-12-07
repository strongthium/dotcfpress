<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Your data

# Your data

## Where it is kept

Everything is in the site's own default database in DotCF (SQLite, or MySQL and MariaDB) and its `uploads` folder.
DotCFPress keeps nothing anywhere else.

| Table | Holds |
|---|---|
| `dp_options` | Every setting: the site's, the theme's and plugins', the menus, saved page builder sections, the AI key and usage, what an import remembers |
| `dp_users` | People who can sign in: user name, name, email, role, about, the password as a salted hash, the two-step secret (encrypted with the site's own secret) and recovery codes (as hashes), the last sign-in |
| `dp_posts` | Posts, pages, projects and testimonials: text, page builder layouts, search fields, reading measures and the AI's analysis |
| `dp_terms`, `dp_post_terms` | Categories, tags and the other terms, and which items have them |
| `dp_media` | The media library: each item's files, sizes, title, alt text, caption, description and tags |
| `dp_forms`, `dp_form_entries` | Forms, and the entries kept: what was sent, the sender's IP address and browser, the page, the time |
| `dp_redirects` | Redirects, and how many times each was used |

`uploads/<year>/<month>/` holds the media files. A backup of the site is a copy of its database and that folder.

## Cookies

Public pages set no cookies. Only the administration, under `/dp-admin/`, has a session cookie, and it ends after 4
hours without a request.

## What is sent anywhere

DotCFPress sends nothing anywhere by itself. The exceptions are the ones you set up:

| | |
|---|---|
| **The AI model you connect** (Settings, **AI**) | What you ask it to work on: an image (as a preview at most 1024 pixels wide, or an SVG's markup) with the titles of the pages that show it; a post's text; for the AI writer, your topic, notes, the text of the reference pages, the site's categories and tags, and the alt text, descriptions and tags of its 80 newest images. Each request goes to the provider you chose with your own key |
| **The reference pages you give the AI writer** | The server fetches each address you list |
| **Mail** | Form entries, confirmations, test mail and leads, through the site's DotCF mail settings |
| **A plugin you switch on** | The GrandRanker importer reads its feed and downloads its images |

Visitors' browsers also fetch from other sites when a page asks them to: the Classic theme's Google Fonts (unless
**Fonts** is set to the system's), the Showroom theme's Google Fonts, YouTube videos (from `youtube-nocookie.com`),
Vimeo videos (asked not to track), and Google Maps in the page builder's Map element. Share links go to each network only when
a visitor clicks one.

← [Writing themes and plugins](writing-themes-and-plugins.md) · [Contents](README.md) · [Messages](messages.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
