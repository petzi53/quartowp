# quartowp 0.0.0.9000

* New `wp_publish()` creates a WordPress draft from a Quarto document. It
  renders the document (or uses the rendered HTML with `render = FALSE`),
  removes the code of executed code cells, keeps tables and other results,
  uploads local images to the media library, and returns a `quartowp_post`
  object that tells you where to find the draft.
* `wp_publish()` has a new argument `code`. With `code = TRUE`, the source
  code of executed code cells stays in the post, without Quarto's copy
  buttons. The default is `FALSE`.
* Blank lines in the HTML are collapsed before the post is sent, so that
  WordPress does not turn them into empty paragraphs or line breaks.
* The `<section>` elements that Quarto puts around every heading are
  removed, and their `id` moves to the heading. Many themes (for example
  Twenty Twenty) give `section` a large vertical padding, which showed up
  as big gaps between the parts of a post.
* Only drafts are created: the post status is fixed to `"draft"`.
* Errors from WordPress (for example 401, 403, or 500) are reported with the
  message from WordPress and a hint.
* Created the initial package infrastructure with Git, renv, testthat,
  and roxygen2.
