#' Extract the post content from rendered Quarto HTML
#'
#' Reads the main part of the document without the title block and without
#' the source code of executed code cells (see [html_remove_code()]).
#'
#' @param file Path to a rendered HTML file.
#'
#' @return A character string containing the HTML content for the post.
#'
#' @keywords internal
html_content <- function(file) {
    html <- xml2::read_html(file)

    html_remove_code(html)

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
