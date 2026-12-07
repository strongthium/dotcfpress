<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Edit post

# Edit post

Where a post, page, portfolio project or testimonial is written. Its name at the top says what it is: **New post**,
**Edit page**, **Edit project**, **New testimonial**. The text is on the left, the panels that go with it on the right;
which panels there are depends on the kind of item.

![The classic editor](editor.png)

## Title and address

| | |
|---|---|
| **Title** | The page's title and its main heading. For a testimonial: the name of the person |
| The address | The site's address, then the item's own part of it, which can be edited. Until you type in it, it follows the title. A taken address gets a number added. **View** opens the published page |

When a published item's address changes, the old address redirects (301) to the new one, as long as **Redirect a
published page's old address when it changes** is on in [Settings](settings.md), **SEO**.

## Page builder or Classic

Posts, pages and projects can be written in either editor; the buttons above the text switch between them.

- A new post, page or project starts in the **Page builder** ([Page builder](page-builder.md)). One that was written in
  the classic editor opens in it.
- **Page builder** on a classic item puts its text into one section, as a text element (or an HTML element, when it
  holds shortcodes, tables, frames or forms).
- **Classic** on a page builder item asks first: the page keeps its content as HTML, but its layout can no longer be
  edited as sections and columns. Switching back before you save undoes it.

Testimonials have only the classic editor, under **What they said**.

## The classic editor

| | |
|---|---|
| **Paragraph**, **Heading 2**, **Heading 3**, **Heading 4**, **Quote**, **Code** | The kind of block the cursor is in |
| **B**, **I** | Bold (Ctrl+B), italic (Ctrl+I) |
| **• List**, **1. List** | Bulleted and numbered lists |
| **Link** (Ctrl+K), **Unlink** | A link asks for its address: `https://…` or `/a-page/` |
| **Image** | An image from the library ([Choose an image](administration.md#choose-an-image)). If it has no alternative text, it says so |
| **Insert…** | A shortcode: **Table of contents**, **Button**, **YouTube video**, **Gallery**, **Latest posts**, **Portfolio**, **Testimonials**, and **Form:** each form ([Shortcodes](shortcodes.md)) |
| **HTML** | The page as HTML, to edit by hand; again to go back |

Pasted text keeps its structure (paragraphs, headings, lists, links, tables) but not the other page's styling.

Clicking a link, a button or an image in the text selects it, and its settings appear at the top of the right-hand side:

| | |
|---|---|
| **Text**, **Link to** | A link's words and address |
| **Style** | A button: **Filled**, **Outline** or **Text link** |
| **Replace image**, **Alternative text**, **Link to** | An image: another from the library, what it shows, and a link around it (empty: no link) |
| **Open in a new tab** | For a link or a linked image |
| **Remove the link**, **Delete** | Remove a link but keep its words, or delete the link and text, the button or the image |
| **Background image** | Clicking the empty part of a section or column with a background image: **Replace image** or **Remove** |

**✕** or Esc deselects it.

## Below the text

| Panel | For | |
|---|---|---|
| **Gallery** | Projects; posts of the Gallery format | **Add images** from the library (the picker stays open for the next until closed), drag to reorder, **×** to remove. The first image leads |
| **Project details** | Projects | Label and value rows shown beside the project, such as Cabinets: Painted two tone, Location: Anytown. A value can be an address. **Add a detail**, **↑** **↓** to reorder, **×** to remove |
| **Excerpt** | Posts, pages, projects | A short summary for listings and search results. Empty: the first words |
| **Search and sharing** | Posts, pages, projects | Below |

## Search and sharing

How the item looks in search results and when it is shared, and how well it is set up for search.

| | |
|---|---|
| The preview | The address, title and description as a search result shows them, cut where search engines cut them |
| **Search title** | The title in search results. Empty: the title. It counts its characters: 30 to 60 shows best |
| **Focus keyword** | What people search for. The checks then look for it |
| **Meta description** | Empty: the excerpt. It counts its characters: 120 to 155 |
| **Advanced**, **Canonical address** | Only when the item's main copy is elsewhere: that address, starting with `https://`. Empty: its own address |
| **Advanced**, **Hide from search engines (noindex)** | Keeps it out of search engines and the sitemap |
| The checks | Below. Their count at the top: **9 of 14 checks pass** |

The checks run as you type, each marked good, to improve, or a problem:

- the search title's length, and the meta description's;
- the number of words (under 300 rarely ranks; under 150 is a problem);
- an H1 in the text (the title already is one), and H2 section headings once there are more than 400 words;
- images without alternative text, and whether there is a featured image;
- links to the site's own pages and to other sites; an address longer than 75 characters;
- with a focus keyword: whether it is in the title, the description, the address and the first paragraph, and how
  often it is used (above about 3% it reads as stuffed);
- without one: a reminder to set one;
- reading ease and grade, and sentences averaging more than 25 words.

The SEO score on the [Dashboard](dashboard.md) comes from these checks, worked out when the item is saved.

## The right-hand side

| Panel | For | |
|---|---|---|
| **Publish** | Everything | **Status**: **Draft** or **Published**. **Date**: when it was published; a future date schedules it. **Save**, and **View** once it is published. Publishing without a date sets it to now |
| **About them** | Testimonials | **Role or place** (Homeowner, Anytown), **Company**, **Rating** (no rating, or one to five stars) |
| **Format** | Posts | **Kind of post**: **Standard**, **Quote** (with **Quote by**; the text is the quote), **Link** (with **Link to**), **Video** or **Audio** (with **Video or audio address**: YouTube, Vimeo, or an `.mp4` or `.mp3` file), **Gallery** (shows the Gallery panel), **Aside (no title)**. Themes show some formats their own way |
| **Layout** | Projects, and types a theme gives layouts | **Project layout**: the theme's default, or one the theme offers. **Subtitle**: a line under the title. **Back to**: the page the "back to the list" link between projects goes to |
| **Reading** | Posts, pages, projects | Words, minutes, level and grade, updated as you type, and whether DotCFPress measured them or the AI. **Analyse with AI** (with a model connected, once saved): below |
| **Categories**, **Tags** (posts), **Portfolio categories**, **Portfolio tags** (projects), **Testimonial categories** | | Categories are ticked; a new one can be typed under them. Tags are typed: Enter or a comma adds one, suggestions come from the ones already used, Backspace removes the last, **×** removes one |
| **Page**, **Project**, **Testimonial** | Pages, projects, testimonials | **Parent** (pages): the page it sits under, which also makes its address. **Template** (pages): **Default** or one the theme offers. **Order**: lower numbers come first |
| **Featured image** (**Photo** for a testimonial) | Everything | Shown at the top, in listings and when it is shared. **Choose image**, **Remove** |

### Analyse with AI

Asks the AI connected in [Settings](settings.md), **AI** to read the saved text. It shows the reading level, grade and
minutes, who the text is for, a summary, what could be better, and a suggested search title and focus keyword.
**Use the suggested title, description and keyword** fills them in under **Search and sharing**; save to keep them. The analysis is kept with the item until its text changes.

With **Reading level and time** set to **Asked of the AI** in Settings, **Writing**, and **Analyse posts with the AI when
they are published** on, the analysis runs by itself when an item is first published.

## Saving

**Save** keeps everything and says **Saved.** or **Saved and published.** Saving measures the words, reading time and
level, works out the SEO score, and, when the address of a published item changed, adds the redirect. A canonical
address that doesn't start with `https://` (or `http://`) is refused.

Nothing is saved until **Save** is pressed, and leaving the page doesn't warn: changes not saved are lost.

← [Posts, Pages, Portfolio and Testimonials](posts.md) · [Contents](README.md) · [Page builder](page-builder.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
