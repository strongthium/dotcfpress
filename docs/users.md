<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Users

# Users

The people who can sign in to the administration. Only admins see this screen; everyone has **Your profile**, opened
by their name at the top right.

## The list

| Column | |
|---|---|
| **Name** | Opens the person's profile |
| **User name** | With **2FA** when two-step sign-in is on |
| **Email** | |
| **Role** | admin, editor or author ([who may open what](administration.md#who-may-open-what)) |
| **Last sign-in** | |
| **Delete** | After asking. Their posts become yours. You can't delete yourself |

**Add a user** opens an empty profile.

## A profile

| | |
|---|---|
| **User name** | For signing in: 3 to 60 letters, digits, dots, dashes or underscores, not used by anyone else |
| **Name** | Shown on posts. Empty: the user name |
| **Email (optional)** | Where mail for this person goes (test mail, notices). It also works in place of the user name when signing in |
| **Role** | **Author**, **Editor** or **Admin**. Not on your own profile |
| **About** | Shown under their posts and on their author page |
| **Password**, **Again** | At least 10 characters. On an existing profile: **Change the password**, and empty leaves it as it is |
| **Save** | |

## Two-step sign-in

Under a saved profile. With it on, signing in also asks for a 6-digit code from an app on your phone, so a stolen
password isn't enough. Each person sets it up for themself.

**To turn it on**, on your own profile:

1. **Set up two-step sign-in**.
2. Open an authenticator app on your phone (Google Authenticator, Microsoft Authenticator, 1Password, Authy…) and add
   an account by scanning the code shown. Can't scan it? Type the key under it into the app (time-based), or use
   **Open in an authenticator app on this device**.
3. **Code from the app**: the 6 digits it shows now. **Turn on** (or **Cancel**).
4. It shows ten **recovery codes**, once. Keep them somewhere safe (a password manager, or on paper): each lets you in
   once if you lose your phone. **Copy the codes** copies them.

**When it is on**, your profile says **On** and how many recovery codes are left. With **Your password**:

| | |
|---|---|
| **New recovery codes** | Ten new ones; the old ones stop working |
| **Turn off** | Back to signing in with only the password |

**For someone else**, an admin sees whether it is on. **Turn off (lost phone)** turns it off for them after asking; they
sign in with only their password until they set it up again.

The app's secret is kept encrypted with the site's own secret, and the recovery codes are kept only as hashes.

← [Plugins](plugins.md) · [Contents](README.md) · [Settings](settings.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
