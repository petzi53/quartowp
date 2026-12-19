#' Read rendered Quarto HTML for further processing
#'
#' Reads the file and, unless `code = TRUE`, removes the source code of
#' executed code cells (see [html_remove_code()]). The result is a parsed
#' document that can be changed step by step, for example by
#' [html_replace_images()], before [html_content()] turns it into the post
#' content.
#'
#' The code is removed first on purpose: images that belong to removed
#' parts of the document must not be uploaded. If the code is kept, the HTML
#' of the code cells stays as Quarto wrote it, except for the copy buttons
#' (see [html_remove_copy_buttons()]).
#'
#' @param file Path to a rendered HTML file.
#' @param code If `TRUE`, the source code of code cells is kept.
#'
#' @return An `xml_document`.
#'
#' @keywords internal
html_read <- function(file, code = FALSE) {
    html <- xml2::read_html(file)

    if (code) {
        html_remove_copy_buttons(html)
    } else {
        html_remove_code(html)
    }

    html
}
