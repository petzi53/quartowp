
<!-- README.md is generated from README.Rmd. Please edit that file -->

# quartowp

<!-- badges: start -->

[![R-CMD-check](https://github.com/petzi53/quartowp/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/petzi53/quartowp/actions/workflows/R-CMD-check.yaml)
<!-- badges: end -->

{**quartowp**} is an R package for publishing Quarto documents to
WordPress.

## What it does

`wp_publish()` takes a Quarto document and creates a WordPress **draft**
from it:

- renders the document with Quarto (or uses the HTML you already
  rendered),
- takes the title and the text from the rendered HTML,
- removes the source code of executed code cells and keeps their results
  (tables, figures, printed output); with `code = TRUE` the code stays,
- uploads local images to the WordPress media library and points the
  text to the uploaded files,
- creates the draft through the WordPress REST API and tells you where
  to find it.

Nothing is ever published: the post status is always `"draft"`. You
review the draft in the WordPress dashboard and publish it there.

## Installation

You can install the development version of `quartowp` from GitHub with:

``` r
# install.packages("pak")
pak::pak("petzi53/quartowp")
```

Alternatively, using remotes:

``` r
# install.packages("remotes")
remotes::install_github("petzi53/quartowp")
```

## Setup

{**quartowp**} needs the [Quarto CLI](https://quarto.org) and a
WordPress site with the REST API enabled. Authentication uses a
WordPress [application
password](https://wordpress.org/documentation/article/application-passwords/)
(not your login password). Store the settings as environment variables,
for example in your user-level `.Renviron`
(`usethis::edit_r_environ()`):

    QUARTOWP_URL=https://your-site.example
    QUARTOWP_USER=your-user-name
    QUARTOWP_APP_PASSWORD=xxxx xxxx xxxx xxxx xxxx xxxx

## Usage

``` r
library(quartowp)

# Render the document and create a draft
wp_publish("index.qmd")

# Use the active document in RStudio or Positron
wp_publish()

# Use the HTML file next to index.qmd instead of rendering again
wp_publish("index.qmd", render = FALSE)

# Keep the source code of code cells in the post
wp_publish("index.qmd", code = TRUE)
```

With `code = TRUE`, the code is taken over as the HTML Quarto wrote it,
except for the copy buttons, which need Quarto’s scripts. Quarto’s
styles are not sent, so syntax highlighting and folded code may look
different in WordPress.

The result is an object of class `quartowp_post` (returned invisibly)
with the post ID, the preview link, the link to the editor in the
WordPress dashboard, the title, and the uploaded images. Printing it
tells you where to find the draft.

## Limitations of version 1

- Only new drafts: no update of existing posts and no publishing.
- Only title and text: no categories, tags, or featured image.
- Only images are uploaded as media (png, jpg, jpeg, gif, webp). SVG is
  rejected by WordPress by default.
- `embed-resources: true` is not supported, because the images are then
  embedded in the HTML.
- No Quarto projects with their own output folder.
- No Quarto CSS or JavaScript: the look of tables and figures depends on
  your WordPress theme. Cross-references, footnotes, and math stay plain
  HTML, and WordPress may filter some HTML elements depending on the
  user role.
- Quarto wraps every heading and its text in a `<section>` element.
  quartowp removes these elements, because some themes give `section` a
  large vertical padding (Twenty Twenty: `padding: 8rem 0`), which
  showed up as big gaps between the parts of a post. The `id` of a
  section moves to its heading, so links to headings keep working. A
  section without a heading (such as the footnotes) loses its `id`.
- The look of drafts was checked with Twenty Twenty (in WordPress) and,
  for the spacing before headings, with the public stylesheets of Twenty
  Twenty-One, Twenty Seventeen, and Twenty Sixteen. Other themes, block
  themes, and themes with page builders or their own post templates may
  look different.
- If an image upload fails, images uploaded before stay in the media
  library, but no draft is created.

## Development status

{**quartowp**} is at an early stage of development and the API may
change.

Contributions, suggestions, and issue reports are welcome.
