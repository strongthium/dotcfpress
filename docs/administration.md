<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › The administration

# The administration

Everything at `/dp-admin/`: the side menu on the left, the top bar, and the screen you opened. On a narrow screen the
side menu folds away behind **Menu** in the top bar.

## The side menu

The site's title at the top goes to the [Dashboard](dashboard.md). Then, for the people allowed to open them:

| | |
|---|---|
| **Dashboard** | [The counts, what needs work, site health, drafts](dashboard.md) |
| **Posts**, **Pages** | [The lists](posts.md) of posts and pages |
| **Portfolio**, **Testimonials** | The same lists for portfolio projects and testimonials. A theme or plugin that adds a content type adds it here too |
| **Media** | [The media library](media.md) |
| **Forms** | [Forms and their entries](forms.md) |
| **Categories & tags** | [Categories, tags and the other kinds of terms](categories-and-tags.md) |
| **AI writer** | [A draft post written by the AI](ai-writer.md) |
| **Appearance** | [Themes](appearance.md) |
| **Menus** | [The theme's menus](menus.md) |
| **Plugins** | [Plugins](plugins.md) |
| **Users** | [People who can sign in](users.md) |
| **Settings** | [The site's settings](settings.md) |
| **Import** | [Import from WordPress](import.md) |
| **View site ↗** | The public site, in a new tab |

## The top bar

The screen's name, then your name, which opens **Your profile** ([Users](users.md)), and **Sign out**.

Messages after an action (**Saved.**, **Moved to the trash.**) show at the top of the next page; messages from things
that happen without leaving the page show for a few seconds at the bottom of the window.

## Who may open what

Each user has a role:

| Role | May |
|---|---|
| **Admin** | Everything |
| **Editor** | Everything except Settings, Import, Users, Appearance, Menus and Plugins |
| **Author** | Write and edit their own posts (and portfolio projects and testimonials), use the AI writer, upload media, and see the Dashboard and their own profile |

The side menu shows only what the role allows. Opening another screen's address says **Not allowed: Your role does not
include this.** Authors see only their own items in the lists.

## Choose an image

Every **Choose image** button (a featured image, a logo, an image in the editor or the page builder, a theme setting)
opens the same dialog:

| | |
|---|---|
| **Search by words or tags** | Searches titles, alt text, descriptions, tags and file names |
| **Upload** | Upload images from your computer, through the Upload dialog below |
| **Not used yet** | Only images no page, post or setting uses yet |
| The images | Click one to use it |
| **Close** | Choose nothing |

## Upload

Uploading (from Media, from Choose an image, or by dropping files on Media) first asks about each file:

| | |
|---|---|
| **File name** | The name in the image's address, which search engines read. It starts as the file's own name, made into lower-case words with dashes. If the name is taken, a number is added to keep it unique (`-2`, `-3`) |
| **Copy details from…** | Gives the new file another image's title, alternative text, caption, description and tags, and writes them into the file. The image is then not described by the AI. Without it: "Not copied: described as new" |
| **Remove** | Undoes Copy details from |
| **Same details for every file: Copy details from…** | With several files: one image's details for all of them |
| **Upload** (or **Upload 3 files**) | |
| **Cancel** | |

The extension shown after the name is the one the file will have: `.webp` for JPEG, PNG and WebP images, which are
converted, and the file's own for SVG, GIF and PDF.

← [Sign in](sign-in.md) · [Contents](README.md) · [Dashboard](dashboard.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
