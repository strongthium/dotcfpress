<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Forms

# Forms

Contact forms, quote requests and sign-ups, designed here and placed on any page with their shortcode, the page
builder's **Form** element, or the editor's **Insert…** menu. Entries are kept here and mailed through the site's mail
settings in DotCF. Spam protection is built in and needs nothing outside the site.

## The list

| Column | |
|---|---|
| **Form** | Its title, opening it in the designer |
| **Shortcode** | `[form slug="contact"]`, to place it |
| **Fields** | How many |
| **Entries** | How many, opening them |
| **Delete** | The form and all its entries, after asking |

**New form** (or **Design one**, when there are none) opens an empty form.

## Designing a form

| | |
|---|---|
| **Title** | Needed |
| **Shortcode name** | The `slug` in its shortcode. Empty: made from the title. A taken name gets a number added |

### Fields

Choose a type and **Add field**. Each field has:

| | |
|---|---|
| **Label** | What the visitor reads |
| **Name** | The name it is kept under. Empty: made from the label |
| **Type** | `text`, `email`, `tel`, `url`, `number`, `date`, `textarea`, `select`, `radio`, `checkboxes`, `checkbox`, `hidden` |
| **Placeholder**, **Help text** | |
| **Width** | **Full** or **Half** (two half fields sit side by side) |
| **Options, one per line** | For `select`, `radio` and `checkboxes` |
| **Value** | For `hidden`: what it sends |
| **Required** | |
| **↑**, **↓**, **Remove** | Reorder or remove it |

Fields are checked when the form is sent, and a field that fails says why under it: a required field left empty
("Please fill in Email."), an email, `https://` address, number, date or phone number that isn't one, a choice that
isn't one of the options. The first email field is the one the reply goes to.

### After sending

| | |
|---|---|
| **Button label** | "Send" at first |
| **Thank-you message** | Shown in place of the form |
| **Or go to** | An address to go to instead, such as `/thank-you/` |

### Notifications

| | |
|---|---|
| **Send entries to** | One or more addresses, separated by commas. The sender's email field becomes the mail's Reply-To. Empty: no mail |
| **Subject** | `{form}` and `{site}` are filled in |
| **Send the sender a copy** | A confirmation to the address the sender typed, with **Copy subject** and **Copy message**, and what they sent |

### Entries and spam

| | |
|---|---|
| **Keep entries here** | On at first |
| **Hidden field robots fill in** | A field people never see. A form that comes back with it filled in is refused |
| **Seconds before it can be sent** | 3 at first. Robots send forms instantly |

A form is also refused when it comes back more than a day after it was shown, or with a forged token. And each address
may send forms only so many times an hour (10 at first: Settings, **Mail**, **Form submissions per address per hour**).
A refused visitor reads "Your message could not be sent. Please wait a moment and try again." or "You have sent this
form several times already. Please try again later."

**Save form** keeps it; **Entries** opens its entries.

## Entries

Newest first, 50 to a page. Each shows when it came, from which address and page, and every field. **Delete** removes
one, after asking. **Download CSV** gives every entry as a spreadsheet file; **Edit the form** goes back to the designer.

← [Image SEO](image-seo.md) · [Contents](README.md) · [Categories & tags](categories-and-tags.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
