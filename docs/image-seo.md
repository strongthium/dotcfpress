<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Image SEO

# Image SEO

Opened from [Media](media.md). The AI looks at every image that needs it and fills in what is missing, so search
engines, screen readers and the AI writer know what each image shows. It needs an AI model that can see images,
connected in [Settings](settings.md), **AI**; until there is one, the page says so.

![Image SEO, with no AI model connected yet](image-seo.png)

## What it fills in

For each image:

- **tags** for every object it identifies and for the kind of space it shows (kitchen, bathroom, basement…), added to
  the tags the image already has;
- **alt text**, where there is none;
- a **title**, where the title is empty or only a file name (`IMG_1234`, `DSC01234`, a name without spaces);
- a **caption**, where there is none;
- a **description**, where there is none or it is shorter than the number of words below.

What a person wrote is kept. The titles of the published pages that show the image are given to the AI, so it knows
where the picture belongs.

## The settings

| | |
|---|---|
| **Images whose description has fewer than** *n* **words** | And every image without alt text. A shorter description is written again; a longer one is kept. 12 at first |
| **At the same time** | **1 image**, **2 images** or **3 images**. More is faster; fewer keeps within an AI provider's rate limits |
| **Write into the files too (XMP metadata in each WebP, JPEG and PNG copy)** | The same title, description, alt text, caption and tags go into each of the image's files, where image search, Windows, macOS and photo tools read them. In an SVG they become its title, description and metadata. GIF and PDF files are left alone |

The settings are remembered for next time.

## Running it

1. **Count the images**: says how many images need it, out of all of them ("14 of 60 images need it").
2. **Optimize**: works through them. A bar and a line show how many are done, failed and left. Each image appears in
   the list as it is done: its new title, alt text, what was filled in, its tags, and how many files it was written
   into.
3. **Stop** stops after the images being worked on.

Changing a setting asks you to count again. If the first 5 images all fail (a wrong key, an account out of credit), it
stops by itself rather than fail every image. Running it again carries on with the images still left.

← [Media](media.md) · [Contents](README.md) · [Forms](forms.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
