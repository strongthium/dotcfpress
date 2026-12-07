<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Page builder

# Page builder

The page builder lays a page out as sections, each with columns, each holding elements: a heading, text, an image, a
button, a portfolio grid. Elements are dragged in and around, words are typed where they appear, and everything else is
set in the inspector on the right. It is one of the two editors of posts, pages and projects
([Edit post](editor.md#page-builder-or-classic)).

![The page builder](builder.png)

The layout is kept with the page and written out as plain HTML when the page is saved. Images are written with their
library id, so the page shows them as WebP in every size; listings (posts, projects, testimonials), forms, galleries,
videos and the contents are written as [shortcodes](shortcodes.md), so they are current whenever the page is shown.

## The toolbar

| | |
|---|---|
| **＋ Add** | Opens the library |
| **↶**, **↷** | Undo (Ctrl+Z), redo (Ctrl+Shift+Z or Ctrl+Y) |
| **🖥**, **▭**, **▯** | The page at the width of a desktop, a tablet or a phone |
| **Outlines** | Shows the edges of sections and columns. Remembered in this browser |

## The library

| Tab | |
|---|---|
| **Elements** | Every element, in groups: Text, Media, Content, Site content, Layout, Dynamic, Advanced |
| **Sections** | Ready-made sections: Hero, Hero with image, Three features, Image and text, Cards, Numbers, Testimonials, FAQ, Call to action, Hero slider, Hero with a raised box, Portfolio with filters, Portfolio carousel, Testimonials slider, Process, Pricing, Team, Logos, Blog posts |
| **Saved** | Sections you saved with **☆**, for every page. **✕** deletes one; pages that used it keep their copy |

**Search** narrows the tab shown. Drag a tile onto the page, or click it to add it after what is selected.

## On the page

An empty page says **Start with a section**: pick its columns, or **Browse ready-made sections**. Under the last section,
**Add a section** offers the same column layouts: one column, two halves, three thirds, four quarters, two thirds and a
third (either way), a quarter, a half and a quarter, and three quarters and a quarter (either way).

| | |
|---|---|
| A section's bar | **⠿ Section 1** (drag to move it), **⚙** its settings, **↑** **↓** move, **⧉** duplicate, **☆** save it to the library (it asks for a name), **✕** delete (asking first when it has elements) |
| An element's bar | **⠿** and its name (drag to move it, into any column), **↑** **↓** move, **⧉** duplicate, **✕** delete |
| **＋** in a column | Adds an element there (**＋ Add an element** in an empty column) |
| Words | Headings, text, buttons, card and feature titles, list items and the like are typed where they are. Selecting words shows a small toolbar: **B**, **I**, link, remove the link, and in text elements a subheading, bulleted and numbered lists, paragraph, and clear formatting |
| A file from the computer | Dropped on an image, card, feature or testimonial element: uploaded and used |

In a list element, Enter adds an item and Backspace in an empty one removes it. In a heading, a title or a button,
Enter does nothing and Shift+Enter starts a new line. Pasted words keep their structure, not the other page's styling.

## Keys

| | |
|---|---|
| Ctrl+Z, Ctrl+Shift+Z or Ctrl+Y | Undo, redo |
| Ctrl+D | Duplicate what is selected |
| Del | Delete what is selected |
| Ctrl+C, Ctrl+V | Copy an element, and paste it after what is selected |
| Alt+↑, Alt+↓ | Move what is selected up or down |
| Esc | Deselect, and close the library |
| Ctrl+B, Ctrl+I, Ctrl+K | Bold, italic and a link, in words being typed |

## The inspector

With nothing selected, it shows these keys. Click a section, a column or an element to change it; the trail at the top
(**Section 1 › Column 2 ›**) selects what it sits in. A colour can be picked, typed, chosen from the swatches, or set
back to the theme's with **✕**.

### A section

| | |
|---|---|
| **Columns** | Another column layout for the section. With fewer columns, the elements of the columns that go move into the last one left |
| **Width** | **Content**, **Wide**, **Full** (the background spans the window, the content keeps the site's width), **Edge to edge** |
| **Padding**, **Height** | The space inside it, and its least height: **Auto** to **Screen** |
| **Vertical alignment** | Of the columns: **Top**, **Middle**, **Bottom**, **Stretch** |
| **Space between columns** | |
| **Background**, **Fade to**, **Fade direction** | A colour, and a second one makes a gradient |
| **Text colour** | |
| **Background image**, **Darken the image**, **The image stays while the page scrolls (parallax)** | |
| **Pull up over the section above**, **A raised box (white, with a shadow)** | For a box that overlaps a hero |
| **Align the content** | For text and buttons that don't set their own |
| **Stack the columns**, **Reverse the order when stacked** | **On phones**, **On tablets** or **Never** |
| **Hide on phones**, **Show on phones only** | |
| **Anchor**, **CSS classes** | An anchor lets links jump to it: `/page/#features` |

### A column

**← Move**, **Move →**, **＋ Column** and **Delete** (asking first when it has elements), then: **Width** (1 to 12
twelfths), **Content** (top, middle, bottom), **Align the content**, **Background**, **Text colour**, **Background
image**, **Darken the image**, **The image grows slowly while hovered**, **Frame inside the edge**, **Padding** and
**CSS classes**.

### An element

Its own settings, then **Advanced**, the same for every element: **Space below**, **Hide on phones**, **Hide on larger
screens**, **Anchor** and **CSS classes**.

## The elements

| Group | Element | Its settings (words are typed on the page) |
|---|---|---|
| Text | **Heading** | Level H1 to H4, alignment, colour |
| | **Text** | Size, alignment (with justify), colour, a large first letter (drop cap) |
| | **List** | Style (bullets, numbers, checks, an icon, none), the icon, size, text and mark colours, the items, one per line |
| | **Quote** | Bar, large or plain; the quote and who said it |
| | **Button** | Text, link, style (**Filled**, **Outline**, **Text link**); an optional second button with its own link and style; alignment (with **Fill**), size, button and text colours, open in a new tab |
| Media | **Image** | The image, alternative text (empty: the image's own), caption, link, size, alignment, rounded corners, shadow |
| | **Gallery** | Images and columns (1 to 6) |
| | **Video** | A YouTube, Vimeo or `.mp4` address, and a title for screen readers |
| | **Hero slider** | Slides, each with an image, a line above the title, title, text, and two buttons; height, text alignment, title colour, how much to darken the images, seconds before the next slide, a hint at the bottom, and whether the first title is the page's main heading (H1) |
| | **Image banner** | An image with a title and subtitle over it, linked |
| | **Video button** | A play button over a picture that plays a YouTube or Vimeo video |
| | **Logos** | Logos in a row (2 to 8), grey until hovered, or sliding |
| | **Map** | An address, zoom and height: a Google map with a link to directions |
| Content | **Feature** | An icon (an emoji or character, or an image), title, text, alignment, a link |
| | **Card** | Image, title, text, a button with its link and style |
| | **Call to action** | Title, text, button and link; side by side or stacked; background, text and button colours |
| | **Testimonial** | A quote, name, role and photo |
| | **Number** | A number with what comes before and after it ($, %, k) and a label |
| | **Accordion / FAQ** | Questions and answers; as FAQ data for search engines; the first one open |
| | **Tabs** | Tabs and their content, underlined or boxed |
| | **Progress bars** | Labels and percentages |
| | **Circle chart** | A percentage in a ring, with a title and text |
| | **Pricing table** | Title, price, what comes after it (/month, from), what is included, a button, standing out as the recommended one, a badge |
| | **Team member** | Photo, name, role, text, links (`Label\|https://…`, one per line) |
| | **Process steps** | Numbered steps with a title and text |
| | **Message box** | Info, success, warning or error, with a title and text |
| | **Countdown** | Days, hours, minutes and seconds until a date |
| Site content | **Blog posts** | The newest posts: boxes, masonry, titles or minimal; columns, how many, a category, images, excerpts |
| | **Portfolio** | Projects: layout (standard, gallery, masonry, Pinterest, list, featured, carousel), columns, a portfolio category, filter buttons, how many, a **Load more** button and how many show first, image shape, space between, what hovering does, what shows under the title, order |
| | **Testimonials** | From Testimonials: slider, grid or list; side by side; a testimonial category; how many; seconds before the next slide |
| Layout | **Space** | Height, 0 to 300 pixels |
| | **Divider** | Solid, dashed or dotted; length or width, thickness, alignment, colour |
| Dynamic | **Form** | One of the site's [forms](forms.md) |
| | **Contents** | Links to the page's headings, with a label |
| Advanced | **HTML** | HTML or shortcodes, shown as written. Scripts run, so check it before publishing. **Open code** edits it in a window (Ctrl+S or Ctrl+Enter saves) |
| | **Code** | Code shown on the page as code |

Listings, forms and maps show on the canvas as a box saying what they will show; the page shows them with the real
content. An element a plugin adds and the builder doesn't know shows as **Shown by a plugin**.

← [Edit post](editor.md) · [Contents](README.md) · [Media](media.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
