#' Read rendered Quarto HTML for further processing
#'
#' Reads the file and removes the source code of executed code cells (see
#' [html_remove_code()]). The result is a parsed document that can be
#' changed step by step, for example by [html_replace_images()], before
#' [html_content()] turns it into the post content.
#'
#' The code is removed first on purpose: images that belong to removed
#' parts of the document must not be uploaded.
#'
#' @param file Path to a rendered HTML file.
#'
#' @return An `xml_document`.
#'
#' @keywords internal
html_read <- function(file) {
    html <- xml2::read_html(file)

    html_remove_code(html)

    html
}
