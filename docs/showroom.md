<p align="center">
  <a href="https://strongthium.com" title="Strongthium Labs"><img src="https://raw.githubusercontent.com/strongthium/.github/main/profile/banner-2200x440.png" alt="Strongthium Labs: Take back control of your internet."></a>
</p>

[DotCFPress](../README.md) › [Manual](README.md) › Showroom

# Showroom

For a business with a showroom and a portfolio: renovators, builders, designers. A dark gold header with a search
button and a Services mega menu, photo headers for service and town pages, project profiles with a photo viewer and a
before and after slider, maroon section headings with a gold ornament, and a dark contact band with the showroom's
details. The pictures are of the made-up ACME Co. in Anytown.

![The front page in Showroom](front.png)

## What it shows

| | |
|---|---|
| The top bar | The phone number, the first line of the showroom hours, the areas served, and the site's social profiles |
| The header | The logo, the main menu, and the search button |
| The photo header | On the front page and service and town pages: the page's featured image behind its title, the summary (its excerpt) and a button, then a maroon band inviting visitors to the showroom with a link to directions. The front page also has a label above the title and service links under it |
| The contact band | Above the footer: a title, text, a button and a card with the phone, address and hours |
| The footer | The site's name, the about text (else the tagline) and social profiles; **Services** and **Company**, the two footer link menus; **Visit the Showroom** with the showroom's details; a row of badges from a page; and the copyright line with the bottom links menu |

### Search

The magnifier in the header (after the menu on computers, beside the menu button on phones) opens a search box over the
page: "Search kitchens, bathrooms, projects and articles". Enter searches the site; Esc, the close button or a click
outside the box closes it. The **/** key opens it from anywhere that isn't a text field. **Show the search button** in
Customize hides it.

### The mega menu

One top-level item of the main menu (**Services** at first) opens a panel of picture cards instead of a list: each of
its sub-items with its page's featured image and summary, beside a box with a label, a line of text and a button, and a
link to all of them. Other items with sub-items open an ordinary dropdown, with the item's own page first as
"… overview".

### Projects

![A project in Showroom](project.png)

A project's page has a title band with breadcrumbs (Portfolio, its category, the project), the cover photo with the
project's details beside it (its category, then each **Project details** row), the text beside a **Like this
project?** card (the photo header's button, the phone number, back to the portfolio), the photo gallery, which opens in
a viewer, a before and after slider when the project has a before photo, links to the previous and next projects, the
project's portfolio tags under **More projects like this**, and more projects.

The before and after slider shows the project's before photo against its after photo (the featured image unless an
after photo is set). The editor has no field for these photos; they come with a project from an import or a plugin.

A portfolio tag's page lists its projects with filters by portfolio category, then **Explore more projects**: the
other tags. Once the **Portfolio page** is set and published, `/portfolio-item/` moves there for good (301), so the
whole portfolio isn't at two addresses.

### Posts and reviews

![A post in Showroom](post.png)

A post shows its category, date and reading time, the image, the text and related articles. A post in the category
named in **Post category holding client reviews** (`feedback` at first) shows as a client review instead, belongs to
the Testimonials page, and stays out of the blog.

## Menus

| | |
|---|---|
| **Main menu** | The header |
| **Footer: services column**, **Footer: company column** | The footer's two link columns |
| **Footer: bottom links (privacy, accessibility)** | The links on the footer's bottom line |

## Page templates

| | |
|---|---|
| **Service or town page (photo header with the title, then the layout)** | |
| **Full width (title band, then the layout across the page)** | |
| **Portfolio (every project, with category filters)** | The page's own text, then every project, filtered by the top portfolio categories |
| **Blog (articles and projects, newest first; testimonials kept out)** | The page's own text, then the articles, with page numbers |
| **Testimonials (every client review)** | The page's own text, then every review post and every testimonial whose author has no review post |
| **Canvas (only the layout: no title band, no contact band)** | |

The page chosen as the home page uses the front page's photo header whatever its template.

## Customize

### Header

| | |
|---|---|
| **Logo height (pixels)** | The logo's height in the header on tablets and computers, 20 to 160; the header grows to fit. Between 1024 and 1199 pixels wide it is shown at 85% of this. 34 at first |
| **Logo for phones** | A stacked or squarer version of the logo for screens narrower than 600 pixels. Empty: the main logo everywhere |
| **Show the search button** | On at first |
| **Logo height on phones (pixels)** | On screens narrower than 600 pixels the logo stretches to fill the space beside the menu button, up to this height (16 to 100). 56 at first |

### Business details

Shown wherever the theme shows them, so they are changed in one place.

| | |
|---|---|
| **Phone number** | In the top bar, the menu panel, the contact band and on every project, as a link that dials it |
| **Email address** | |
| **Showroom address**, **Showroom hours** | One line per row |
| **Directions link** | A Google Maps (or other) address that opens directions to the showroom |
| **Areas served** | Comma separated. In the top bar ("Serving …") |

### Photo headers

| | |
|---|---|
| **Front page: label above the title**, **Front page: service links under the title** | The links one per line: `Label \| /address/` |
| **Service and town pages: label above the title** | |
| **Button text**, **Button link** | The photo header's button, also used by the project card and the mega menu |
| **Band under the photo: text**, **Band under the photo: link text** | The maroon band. Empty text: no band. The link opens the directions link |

### Main menu

**Menu item shown as a mega menu** (the label of a top-level item of the main menu), and the panel's **label**, **text**
and **button**.

### Contact band

**Show the contact band above the footer**, and its **Label**, **Title**, **Text**, **Button text** and **Button link**.
Pages whose layout ends with their own contact band, and Canvas pages, don't show it twice.

### Projects, testimonials and blog

| | |
|---|---|
| **Portfolio page** | Where "Portfolio" in breadcrumbs and "All projects" links go. None: `/portfolio-item/` |
| **Testimonials page**, **Blog page** | |
| **Post category holding client reviews** | Its slug |
| **Show projects in the blog** | Projects appear among the articles, marked "Project" |
| **Items per blog page** | 12 at first |

### Footer

**About text** (empty: the tagline); **Badges from a page** (a page laid out with the page builder, such as association
logos and review badges, shown in a row above the footer's bottom line); **Copyright line** (empty: © the year and the
site's name).

## Shortcodes

The business details in any page or page builder text, so they change with Customize:

| | |
|---|---|
| `[sr_contact_band]` | The dark contact band with the showroom card (`title="…"` and `text="…"` change its words) |
| `[sr_contact_card]` | Only the card: phone, address, hours, button. For a page builder column |
| `[sr_contact_details]` | The showroom details as a list: phone, address, hours, email, directions |
| `[sr_phone]`, `[sr_email]`, `[sr_address]`, `[sr_hours]`, `[sr_areas]` | One of them |
| `[sr_icon name="phone"]` | An icon: phone, mail, pin, clock, arrow, quote, search, chevron, prev, next, close |

The theme loads its fonts from Google Fonts.

← [Classic](classic.md) · [Contents](README.md) · [Reading progress and callouts](reading-progress.md) →

<!-- strongthium-links -->

---

<p align="center"><sub>
<b>Strongthium open-source tools:</b> <a href="https://github.com/strongthium/emudhra-security-patch">eMudhra Security Patch</a> · <a href="https://github.com/strongthium/folder-size">Folder Size</a> · <a href="https://github.com/strongthium/health-reminder">Health Reminder</a> · <a href="https://github.com/strongthium/host-dossier">Host Dossier</a> · <a href="https://github.com/strongthium/music-id">Music ID</a> · <a href="https://github.com/strongthium/outbound-watch">Outbound Watch</a> · <a href="https://github.com/strongthium/raw-convert">RAW Convert</a> · <a href="https://github.com/strongthium/video-dispatch">Video Dispatch</a> · <a href="https://github.com/strongthium/webdav-server">WebDAV Server</a> · <a href="https://github.com/strongthium/word-link">Word Link</a><br>
<b>More from Strongthium:</b> <a href="https://strongthium.com/linux-server-firewall">Guard</a> · <a href="https://strongthium.com/self-hosted-mail-server">Mail</a> · <a href="https://strongthium.com/self-hosted-live-chat">Chat</a> · <a href="https://strongthium.com/windows-ssh-client">Remote</a> · <a href="https://strongthium.com/twilio-sms-desktop-app">SMS</a> · <a href="https://strongthium.com/time-tracking-invoicing-software">Work</a> · <a href="https://strongthium.com/windows-registry-editor">Registry</a> · <a href="https://strongthium.com/cfml-server">DotCF</a> · <a href="https://strongthium.com/video-conferencing-dial-up-modem">Convey</a><br>
<a href="https://strongthium.com">Strongthium Labs</a> · Take back control of your internet.
</sub></p>
