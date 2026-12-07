<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Installing on DotCF

# Installing on DotCF

DotCFPress is a folder of CFML that runs as a site in DotCF. Everything the server does for the site stays in the
site's own DotCF settings: its database, its mail, its response headers, which folders it may write, and which
addresses may open the administration. DotCFPress only reads them, and never asks for a database password or a mail
server of its own.

## The site in DotCF

| Step | In the DotCF administrator |
|---|---|
| **1. The site** | Put DotCFPress's files in a folder, and add a site for it under **Sites** |
| **2. A database** | Add one under **Servers**, the site's server, **Databases**. SQLite needs only a file name; MySQL or MariaDB need the host, database, user and password. Then open **Sites**, the site, **Databases**, tick it and make it the site's **default database** |
| **3. Pretty links** | Under **Sites**, the site, **URL rewrite**, switch it on and add the **Front controller** preset: anything that isn't a file or a folder goes to `/index.cfm`. Without it pages still work, at `/index.cfm/hello-world/` |
| **4. Uploads** | Under **Sites**, the site, **Security**, **Writable**, add the folder `uploads`. Nothing else in the site needs to be writable |
| **5. Mail** (optional) | Set up mail for the site's server, so forms, test mail and the lead webhook can send |
| **6. The administration** (optional) | Under **Sites**, the site, **Security**, **IP-restricted folders**, add `/dp-admin/` to let only your own addresses open it. The public site keeps working |

Only `/index.cfm` and the pages in `/dp-admin/` can be requested. Any other `.cfm` or `.cfc` in the folder (themes,
plugins, `core`) answers with the site's 404 page.

## The first run

Open `/dp-admin/`. Until there is a user, it shows **Set up DotCFPress**.

| | |
|---|---|
| **User name** | 3 to 60 letters, digits, dots, dashes or underscores |
| **Password** and **Again** | At least 10 characters, the same twice |
| **Site name (optional)** | Opens **Site title**. Empty: "My site", until you change it in [Settings](settings.md) |
| **Set up the site** | Creates the tables, the first administrator, and something to look at |

If the site has no database yet, the page says so instead, with the steps above. Fix it in DotCF and reload the page.

Setup creates, in an empty database:

- a post, "Hello from DotCFPress", in the category News with the tag welcome;
- an **About** page;
- a **Contact** form (name, email, message) and a **Contact** page that shows it;
- a main menu of Home, About and Contact.

Then it sends you to [Sign in](sign-in.md). Everything else waits for [Settings](settings.md) and Your profile: the
site's name and address, your email, and two-step sign-in.

## After setting up

1. **Settings**, **General**: the site title, tagline, address, language, logo and icon.
2. Your name at the top right opens **Your profile**: add an email address, then **Set up two-step sign-in**.
   **Settings**, **Mail**: the sender, then send yourself a test.
3. **Appearance**: a theme and its settings. **Menus**: the theme's menus.
4. The **Dashboard**'s **Site health** says whether the database, uploads, pretty links and the AI are set up.

Moving a WordPress site? See [Import from WordPress](import.md).

## Updating

Replace DotCFPress's files with the new ones, keeping `uploads`. DotCFPress notices changed components within 5
seconds and starts afresh on the next request; when the new version's tables differ, it brings them up to date
itself. Your content, settings and media are in the database and `uploads`, so nothing is lost.

There is no update button in the administration and DotCFPress never looks for updates by itself.

[Contents](README.md) · [Sign in](sign-in.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
