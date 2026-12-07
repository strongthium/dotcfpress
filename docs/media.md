<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Media

# Media

The media library: every image and file the site has, what each one is, and where it is used.

![Media](media.png)

## What happens to an upload

| File | Kept as |
|---|---|
| JPEG, PNG, WebP | WebP at every width the site makes (Settings, **Media**: 320, 640, 960, 1280 and 1920 pixels at first) that is smaller than the image, plus one JPEG or PNG for browsers and social networks that don't read WebP. Scaled to the largest width kept (2560 at first). Camera data, location included, is removed |
| SVG | One file, still a drawing (sharp at any size), made safe: no scripts, event handlers or outside references |
| GIF | As uploaded, so animations keep moving |
| PDF | As uploaded |

Anything else is refused, and so is a file over the largest upload (20 MB at first). Files go into
`uploads/<year>/<month>/`. With an AI model connected and **Describe and tag new images with the AI** on (Settings,
**Media**), each new image gets alternative text, a title, a caption, a description and tags.

Pages show images as `<picture>` with every WebP width, so each browser fetches the smallest one that is sharp on its
screen, with the image's width, height and alternative text.

## The toolbar

| | |
|---|---|
| **Search words, alt text and tags** | Titles, alternative text, descriptions, tags, and the names files were uploaded as and are kept as |
| **All tags** | Only the images with one tag, each with how many have it |
| **Not used yet** | Only items no page, post or setting uses |
| **Tiles**, **Details** | Pictures in a grid, or a list with each file's name, alt text, size, format, bytes and date. Remembered in this browser |
| **Image SEO** | [Image SEO](image-seo.md) |
| **Upload** | Choose files; the [Upload](administration.md#upload) dialog asks each one's name first |

Files can also be dropped on the box under the toolbar. While they upload it says what it is doing ("Uploading 2 of 5,
converting and describing…"), then how many were added and what was refused.

## An item

| | |
|---|---|
| **!** | It has no alternative text |
| The link icon and a number | How many places use it. Click it for **Where it is used** |
| **ⓘ** | Its details, at the side |
| The bin | Delete it and all its sizes. If it is used, it says how many places will lose it |

48 items show at a time; **Previous** and **Next** page through the rest.

## Details

Clicking an item opens it at the side: a preview, then what it was uploaded as, its size in pixels, its format and
bytes against the bytes uploaded (and how much smaller it became), how many files it has, when, and whether the AI
described it.

| | |
|---|---|
| **Used in *n* places** | Opens **Where it is used** |
| **File name** | The name in its address. Renaming it updates every page, post and setting that shows it, and the old addresses redirect to the new ones. A taken name gets a number added |
| **Title** | |
| **Alternative text** | What the image shows, for people who can't see it. Needed for accessibility and search |
| **Caption** | Shown under the image where a page shows captions (galleries, the `[image]` shortcode) |
| **Description** | |
| **Tags** | Comma separated. Used to find images, and by the AI writer to choose them |
| **Save** | Saves the fields, and renames the files first when the file name changed |
| **Describe with AI** | With a model connected: the AI looks at the image and fills in its alternative text, title, caption, description and tags |
| **Copy address** | The file's full address, to the clipboard |
| **Delete** | As the bin above |

## Where it is used

A window listing every page, post and project (of any status) that shows the item, and how many times, with "featured
image included" when it is also the featured image. Each has **Edit**, **View** (when it has an address) and **Swap
image…**. Below them, **Site settings** lists the settings that use it (the logo, the site icon, the default share
image, a theme's settings), each with **Open**.

**Swap image…** asks for another image, then puts it in this one's place everywhere that page shows it: in its text or
layout (with its alternative text, size and address), in `[gallery]` and `[image]` shortcodes, in its gallery and as its
featured image. The page is saved with the change. It says how many places were changed, and how many couldn't be.

← [Page builder](page-builder.md) · [Contents](README.md) · [Image SEO](image-seo.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
