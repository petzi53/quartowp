#' Extract the post content from rendered Quarto HTML
#'
#' Takes the main part of the document without the title block. The
#' document should come from [html_read()], so that the source code of
#' executed code cells is already removed.
#'
#' @param html An `xml_document`, see [html_read()].
#'
#' @return A character string containing the HTML content for the post.
#'
#' @keywords internal
html_content <- function(html) {
    main <- xml2::xml_find_first(html, "//main")

    content <- xml2::xml_children(main)

    content <- content[
        xml2::xml_name(content) != "header"
    ]

    paste(
        as.character(content),
        collapse = "\n"
    )
}
