<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Markdown for AI agents

# Markdown for AI agents

Pages, posts and projects answer in Markdown when a client asks for it, with an `Accept: text/markdown` header: just the
title and the text, without the theme around them. AI agents and search tools read it more easily; visitors' browsers
never ask for it, so they never see it.

Switch it on in [Plugins](plugins.md). It has one setting:

| | |
|---|---|
| **Answer in Markdown for the homepage, categories and other listings too** | Off at first. A listing answers with the site's title and a list of its items, each linked, with a line from each |

## What a client gets

A client whose `Accept` header lists `text/markdown` (and doesn't rank it below `text/html`) gets:

- the title as a heading, then the item's meta description as a quote, when it has one;
- the text as Markdown: headings, paragraphs, lists, links (as full addresses), images, emphasis, quotes, code and
  simple tables;
- `Content-Type: text/markdown`, and an `X-Markdown-Word-Count` header with the number of words.

Every page it covers also sends `Vary: Accept`, so caches keep the HTML and the Markdown apart.

```
curl -H "Accept: text/markdown" https://example.com/about/
```

← [Reading progress and callouts](reading-progress.md) · [Contents](README.md) · [Lead webhook](lead-webhook.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
