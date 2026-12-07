<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Plugins

# Plugins

The plugins in the site's `plugins` folder. A plugin adds to DotCFPress without changing it: something on every page,
a shortcode, an address of its own, a job that runs by itself.

| Column | |
|---|---|
| **Plugin** | Its name, version and author. A plugin that failed to start shows why, in red |
| **Description** | What it does, and any folder it needs to write |
| **Switch on**, **Switch off** | Takes effect on the next page |
| **Settings** | For a plugin that is on and has settings or a page of its own |

A plugin that fails to start is skipped instead of taking the site down: **The plugin could not start:** and the reason.

## A plugin's page

**Settings** opens the plugin's page, titled with its name: its settings, with what each does under it, and **Save**,
then whatever page of its own it has (the GrandRanker importer has **Import now** and its last import there). The
controls are the same kinds as a theme's ([Appearance](appearance.md#customize)).

Four plugins come with DotCFPress:

| | |
|---|---|
| [Reading progress and callouts](reading-progress.md) | A reading bar on posts, an "Updated on" note, and a `[callout]` shortcode. Also the example to start a plugin from |
| [Markdown for AI agents](markdown-agents.md) | Pages in Markdown for clients that ask for `text/markdown` |
| [Lead webhook](lead-webhook.md) | An address lead forms (Google Ads, Facebook, landing page tools) post to |
| [GrandRanker feed importer](grandranker.md) | A GrandRanker feed's articles brought in as posts, every hour or day |

Plugins are folders in `plugins/` with a `plugin.json` and a `Plugin.cfc`. To write one, see
[Writing themes and plugins](writing-themes-and-plugins.md).

← [Menus](menus.md) · [Contents](README.md) · [Users](users.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
