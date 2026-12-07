<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Import from WordPress

# Import from WordPress

Brings a WordPress site over from a copy of its database (a `.sql` dump from phpMyAdmin, mysqldump or Navicat) and its
`wp-content` folder. Nothing in WordPress is changed: it only reads the copies. Only admins can open it (**Import** in
the side menu).

## What comes over

| | |
|---|---|
| **Images** | Every image the content uses (or every image in the library), re-encoded into the [media library](media.md) with their alt text and captions |
| **Categories and tags** | |
| **Posts and pages** | With their addresses, excerpts, dates, featured images, parents and order; drafts too, as drafts, when asked. You become their author |
| **Portfolio projects and testimonials** | From themes with those types (the Qode and Edge themes) |
| **Page builder layouts** | WPBakery layouts and the Qode/Edge themes' elements become [page builder](page-builder.md) layouts. An element with no match is kept as an HTML element and listed in the notes |
| **Sliders** | Slider Revolution sliders |
| **Forms** | Contact Form 7 forms |
| **The menu** | |
| **SEO** | Titles and descriptions from Yoast and other SEO plugins |
| **Old addresses** | As [redirects](settings.md#redirects): old slugs and old image addresses |
| **The site's settings** | When asked: the title, homepage, logo, social profiles, custom CSS and the theme's options |

Code the old theme had in its own files (analytics, chat widgets, verification tags) is not in the database: add it in
[Settings](settings.md), **Code**.

## The form

| | |
|---|---|
| **Database dump** | The full path of the `.sql` file on the server, such as `C:\backups\mysite\database.sql`. A dump may hold other tables too: only WordPress's are read |
| **wp-content folder** | Where the images are (its `uploads` folder). The site's folder, or a folder DotCF lets this site read (**Sites**, the site, **Security**) |
| **Table prefix** | Found by itself (`wp_`, …) when left empty |
| **Import drafts too (as drafts)** | On at first |
| **Every image in the library, not only those the content uses** | Off at first |
| **The site's title, homepage, logo, social profiles, custom CSS and the theme's options** | On at first |
| **Read the database** | Reads the dump and shows what is in it |

The paths are remembered for next time.

## Reading and importing

**Read the database** shows the WordPress site's title and address, its theme, its table prefix, how many sliders it
has, its plugins, and how many of each kind of content there is, then how many images there are to import (and how many
were imported before).

**Import** then brings the images over a few at a time (**Images: 40 of 120**), then the posts, pages, projects, menus
and settings. When it is done, **Imported** lists how many images, categories and tags, posts, pages, portfolio
projects, testimonials, forms, menus and redirects it brought, and the notes: things it couldn't match or needs you to
check. **See the pages** and **View the site** follow.

If it stops (a time limit, a file it can't read), it says why; importing again carries on where it stopped.

## Importing again

An import can run again: what it brought over before is updated, not added twice, because it remembers WordPress's ids.
Once one has run, **Forget the earlier import** appears: after asking, it forgets those ids (what was brought over stays),
so the next import adds everything again as new.

← [Settings](settings.md) · [Contents](README.md) · [Aurora](aurora.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
