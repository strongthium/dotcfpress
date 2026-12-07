<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Reading progress and callouts

# Reading progress and callouts

A thin bar at the top of posts showing how far the reader is, an "Updated on" note on posts edited after they were
published, and a `[callout]` shortcode for tips, notes and warnings. It is also the example plugin to start from: it
has an action, a filter, a shortcode and settings, each in a few lines (`plugins/reading-progress/Plugin.cfc`).

Switch it on in [Plugins](plugins.md); **Settings** opens these:

| | |
|---|---|
| **Bar colour (empty: the theme's accent)** | |
| **Show the bar on pages too** | Off at first: posts only |
| **Show "Updated on" above posts edited after publishing** | On at first. Shown when a post was changed a day or more after it was published |

## The callout shortcode

```
[callout type="tip" title="Measure twice"]Order samples before you choose a colour.[/callout]
```

| Attribute | |
|---|---|
| `type` | `tip` (green, 💡), `note` (blue, ℹ️) or `warning` (orange, ⚠️). `note` when left out |
| `title` | Empty: the type's name ("Tip", "Note", "Warning") |

The text between `[callout]` and `[/callout]` is the callout's.

← [Showroom](showroom.md) · [Contents](README.md) · [Markdown for AI agents](markdown-agents.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
