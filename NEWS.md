# quartowp 0.0.0.9000

* New `wp_publish()` creates a WordPress draft from a Quarto document. It
  renders the document (or uses the rendered HTML with `render = FALSE`),
  removes the code of executed code cells, keeps tables and other results,
  uploads local images to the media library, and returns a `quartowp_post`
  object that tells you where to find the draft.
* Only drafts are created: the post status is fixed to `"draft"`.
* Errors from WordPress (for example 401, 403, or 500) are reported with the
  message from WordPress and a hint.
* Created the initial package infrastructure with Git, renv, testthat,
  and roxygen2.
