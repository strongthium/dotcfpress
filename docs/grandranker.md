<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › GrandRanker feed importer

# GrandRanker feed importer

Brings the articles of a GrandRanker feed (RSS) in as posts on its own, every hour, twice a day or once a day: their
text, featured image and structured data. Articles already brought in are skipped, or updated when they change.

Switch it on in [Plugins](plugins.md); **Settings** opens its page.

## Settings

| | |
|---|---|
| **Feed address** | Your GrandRanker feed's address (it usually ends in `.xml`). Nothing is read until it is set |
| **New articles are** | **Published**, or **Drafts, to review first** |
| **Category (its slug)** | The category new articles go in. Empty: none |
| **Look for new articles** | **Every hour**, **Twice a day** or **Once a day** |
| **Bring in the featured image** | On at first. The article's image is downloaded into the media library |
| **Update articles brought in before when the feed changes them** | Off at first |
| **Print the articles' structured data (schema.org)** | On at first: the article's own JSON-LD goes into its post's head |

## Import

Under the settings, the plugin's own page says how often the feed is read and when it was last read. **Import now**
reads it at once.

The feed is read when it is due and the site has a visitor, in the background, so the visitor isn't kept waiting.

For each article, the table under **Import** says what happened, linking to the post:

| | |
|---|---|
| **imported** | A new post: "Published" or "Saved as a draft" |
| **updated** | "Updated from the feed", with the update setting on and the article changed |
| **skipped** | "Already imported", or "In the trash: not brought back" |
| **failed** | Why, such as "The article has no text" |

A new post takes the last part of the article's address as its own, its date (unless the date is still to come), its summary as the excerpt, and
the site's first admin as its author. Scripts, styles, frames and event handlers in an article's text are removed.
A feed that can't be read says why above the table.

← [Lead webhook](lead-webhook.md) · [Contents](README.md) · [Shortcodes](shortcodes.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
