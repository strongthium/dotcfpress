<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Sign in

# Sign in

The page at `/dp-admin/login.cfm`. Every page of the administration sends you here when you aren't signed in, and
back to the page you asked for afterwards.

## Signing in

| | |
|---|---|
| **User name** | Your user name, or your email if your profile has one |
| **Password** | |
| **Sign in** | |
| **← Back to the site** | The site's home page |

## Two-step sign-in

When your profile has two-step sign-in on, a right password leads to **Two-step sign-in**:

| | |
|---|---|
| **Code** | The 6 digits your authenticator app shows for this site, or one of your recovery codes (`xxxxx-xxxxx`) |
| **Continue** | |
| **Use a different account** | Back to the first step |

The second step must follow the password within 5 minutes. Each code from the app works once; codes change every 30
seconds, so a code that is refused often means the phone's clock is off. A recovery code works once and is then
crossed off: signing in with one says how many are left, and warns when fewer than 3 are. Make new ones in
[Your profile](users.md#two-step-sign-in).

Set it up for yourself in [Your profile](users.md#two-step-sign-in). An admin can turn it off for someone who lost
their phone.

## Being locked out

Failed sign-ins (passwords and codes) are counted for each address they come from. After 5, that address is refused
for 15 minutes: **Too many failed sign-ins from your address. Try again in 15 minutes.** A successful sign-in clears the
count. Failed sign-ins are written to the server's `dotcfpress` log with the name tried and the address.

## Signing out

**Sign out** at the top right of every page. A session also ends after 4 hours without a request.

Signing in sets a session cookie for `/dp-admin/` only. Public pages set no cookies.

← [Installing on DotCF](installing.md) · [Contents](README.md) · [The administration](administration.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
