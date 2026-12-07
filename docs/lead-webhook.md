<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Lead webhook

# Lead webhook

An address other services post leads to: Google Ads lead forms, Facebook, landing page tools. Each lead is mailed as a
readable table and kept with the entries of a form, so none is lost when mail fails.

Switch it on in [Plugins](plugins.md); **Settings** opens these:

| | |
|---|---|
| **Address** | The path the service posts to, such as `/leads-4c6946fd.php`. Make it hard to guess. When moving a site, keep the old address here so the service needn't change |
| **Mail leads to** | One or more addresses, separated by commas. Empty: no mail |
| **Subject** | "New lead" at first |
| **Key** | When set, only posts carrying it are accepted: Google Ads sends it as `google_key`, other services as `?key=` on the address. Empty: any post is accepted |
| **Keep leads with the entries of the form** | A form's slug, `leads` at first. The form is made (without fields) when there is none. Empty: leads are only mailed |

Then give the service the site's address with that path, such as `https://example.com/leads-4c6946fd.php`, and the key.

## What it does with a post

A `POST` to the address, as JSON or as a form, is taken by the plugin before any page:

- A wrong or missing key (when one is set) is answered `403 Forbidden`.
- A Google Ads lead's columns (Full Name, Email, Phone…) become the rows, with the campaign, ad group, form, click and
  lead ids, and whether it is a test. Anything else posted becomes a row per field.
- The rows are kept as an entry of the form, with the time and the address it came from, and mailed through the site's
  mail settings. A failure of either is written to the server's `dotcfpress` log.
- The service gets `200` with an empty body, as webhooks expect.

The form's [Entries](forms.md#entries) show each lead's date and address; they list a lead's own rows only for fields
the form has, so the mail is where a lead is read.

← [Markdown for AI agents](markdown-agents.md) · [Contents](README.md) · [GrandRanker feed importer](grandranker.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
