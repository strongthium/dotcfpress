<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Messages

# Messages

The messages DotCFPress can show when something is wrong, what they mean, and what to do.

## Setting up and signing in

| Message | What to do |
|---|---|
| **Set up DotCFPress**, with **Give the site a database** | The site has no default database in DotCF. Add one under **Servers**, the site's server, **Databases**, tick it under **Sites**, the site, **Databases** as the default, and reload ([Installing](installing.md)) |
| **The two passwords are different** | Type the same password in both boxes |
| **Use a password of at least 10 characters** | |
| **Choose a user name of 3 to 60 letters, digits, dots, dashes or underscores** | |
| **Someone already uses that user name** (or **that email address**) | Choose another |
| **That user name and password don't match.** | Check both; your email works in place of the user name if your profile has one |
| **That code isn't right. Codes change every 30 seconds; check your device's clock.** | Type the code the app shows now; if it keeps failing, set the phone's clock to set itself |
| **That code doesn't match. Type the 6 digits the app shows now.** | When turning two-step sign-in on: the app was set up with another key, or the code changed |
| **Sign in again.** | Two-step sign-in was turned off for the account while you were signing in. (When the second step takes more than 5 minutes, the page simply asks for the password again.) |
| **Too many failed sign-ins from your address. Try again in 15 minutes.** | Wait. A successful sign-in from that address clears the count |
| **You signed in with a recovery code; *n* left.** | Make new ones in Your profile if you are running low |
| **The form expired. Go back, reload the page and try again.** | The page was open too long, or you signed out in another tab: reload it and do it again |
| **Not allowed: Your role does not include this.** | Your role doesn't open that screen ([who may open what](administration.md#who-may-open-what)) |

## Content and media

| Message | What to do |
|---|---|
| **That item no longer exists.** | It was deleted, perhaps in another tab |
| **The canonical address must start with https://** | Type the full address, or leave it empty |
| **A name is needed** | A category or tag needs a name |
| **A category can't be its own parent.** | Choose another parent |
| **DotCF does not let this site write its uploads folder.** … | In DotCF open **Sites**, the site, **Security**, and under **Writable** add the folder `uploads` (switched on). The Dashboard's Site health says the same |
| ***name*: only JPEG, PNG, WebP, GIF, SVG and PDF files can be uploaded** | Convert the file first |
| ***name* is larger than 20 MB** | Make it smaller, or raise **Largest upload** in Settings, **Media** (DotCF's site settings may limit requests too) |
| ***name* is not an image DotCF can read** | The file is damaged, or not what its extension says |
| **Give the file a name with some letters or numbers.** | When renaming a media item |
| ***name* already exists.** / **… isn't named like this item's other files, so it can't be renamed safely.** | Choose another name; an item whose files were renamed by hand can't be renamed here |
| **That image has no alternative text yet: add it in Media.** | A reminder after inserting an image without alt text |

## AI, mail and plugins

| Message | What to do |
|---|---|
| **No AI model is connected.** / **Connect a model in Settings, AI to use the writer.** | Connect one in [Settings](settings.md), **AI** |
| **Connect an AI model first (Settings, AI)** | The same, for Image SEO |
| **Give a topic, reference addresses, or both** | The AI writer needs something to write about |
| **Failed:** and the provider's message, after **Test the connection** | Check the key, the model's name and, for a compatible server, the base URL. Save first, then test |
| A reference page marked with an error, or "no readable text" | The page couldn't be fetched or had too little text; the draft is written without it |
| **Your profile has no email address to send the test to. Add one in Your profile.** | |
| A mail error after the test | The site's server has no working mail in DotCF (**Servers**, the server, **Mail**) |
| ***address* is not an email address** | In a form's **Send entries to** |
| **The sender must be an email address** | In Settings, **Mail** |
| **The site address is a scheme and host only, like https://example.com** | In Settings, **General** |
| **The *network* address must start with https://** | In Settings, **Social** |
| **The plugin could not start:** and the reason | The plugin is left off. Its error also shows in red in [Plugins](plugins.md) |
| **That plugin is not switched on.** | Switch it on before opening its settings |

Errors the server can't explain to you are written to the server's `dotcfpress` log, with what was being done.

## On the public site

| Message | |
|---|---|
| **Please check the fields marked below.** | A form came back with a field to fix, each marked under it |
| **Your message could not be sent. Please wait a moment and try again.** | The form looked like a robot's: sent too fast, much later, or with the hidden field filled |
| **You have sent this form several times already. Please try again later.** | The address reached the hour's limit |
| **This form no longer exists.** | The form was deleted while the page was open |

← [Your data](your-data.md) · [Contents](README.md)

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
