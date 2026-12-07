<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Dashboard

# Dashboard

The first screen after signing in: how much there is, which published pages need work, whether the site is set up
right, and the drafts.

![The dashboard](dashboard.png)

## The counts

Four boxes, each opening its list:

| | |
|---|---|
| **Published posts** | With how many drafts and how many are scheduled |
| **Pages** | Published pages, with how many drafts |
| **Media items** | Everything in the media library |
| **Form entries** | Entries kept by every form, with how many forms there are |

## Needs attention

Published posts, pages and projects whose SEO score is under your target, or whose text reads above your grade, worst
first. The line at the top says the two limits; **change** opens [Settings](settings.md), **Writing**, where they are set
(70 and grade 10 at first).

| Column | |
|---|---|
| **Page** | Its title, opening it in the editor, and its kind (Page, Post, Project) |
| **SEO** | The score, out of 100: green at or above the target, amber under it, red under 60% of it |
| **Reading** | The grade it reads at and its level (Beginner to Expert): green at or under your grade, amber over it, red more than 3 over. A dash when it hasn't been measured |
| **Improve** | Opens it in the editor at **Search and sharing** |

The SEO score is the editor's own checklist ([Edit post](editor.md#search-and-sharing)), kept with each item when it is
saved: a check that passes counts 1, one to improve ½, a problem 0. A page of fewer than 80 words is never listed for
its reading grade: grades mean little on a gallery or a contact page.

The first 10 are shown; **All *n* pages** under them shows them all (up to 500). When nothing needs work, it says so.

## Site health

| | |
|---|---|
| **Database** | SQLite or MySQL / MariaDB: the site's default database in DotCF |
| **Uploads** | Whether DotCF lets the site write `uploads/`, and if not, how to allow it |
| **Links** | Whether pretty links (`/hello-world/`) are on. If not, pages are at `/index.cfm/hello-world/` until the site has the Front controller rewrite rule in DotCF; DotCFPress notices on the next visit |
| **AI** | The provider and model connected, and how many requests it has had; or **Connect a model**, which opens [Settings](settings.md), **AI** |
| **Administration** | A reminder that `/dp-admin/` can be limited to some addresses in DotCF |

## Drafts

The six drafts changed last, of any kind, with when. **New post** starts one. With none: **Let the AI writer start one**
or **write a post**.

← [The administration](administration.md) · [Contents](README.md) · [Posts, Pages, Portfolio and Testimonials](posts.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
