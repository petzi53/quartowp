#' Extract the post content from rendered Quarto HTML
#'
#' Takes the main part of the document without the title block. The
#' document should come from [html_read()], so that the source code of
#' executed code cells is already removed. Blank lines are collapsed (see
#' [html_collapse_blank_lines()]). The `<section>` elements are removed
#' (see [html_unwrap_sections()]); the document is changed in place.
#'
#' @param html An `xml_document`, see [html_read()].
#'
#' @return A character string containing the HTML content for the post.
#'
#' @keywords internal
html_content <- function(html) {
    html_unwrap_sections(html)

    main <- xml2::xml_find_first(html, "//main")

    content <- xml2::xml_children(main)

    content <- content[
        xml2::xml_name(content) != "header"
    ]

    content <- paste(
        as.character(content),
        collapse = "\n"
    )

    html_collapse_blank_lines(content)
}

#' Collapse blank lines in HTML text
#'
#' Removing code cells and serializing the document leave blank lines in
#' the HTML. WordPress turns blank lines in a post without block markup into
#' paragraphs and line breaks (`wpautop`), which shows up as extra vertical
#' space. Blank lines inside `<pre>` blocks are kept, because they can be
#' part of code or printed output.
#'
#' @param x A character string with HTML.
#'
#' @return A character string in which every run of blank lines outside
#'   `<pre>` blocks is replaced by a single line break.
#'
#' @keywords internal
html_collapse_blank_lines <- function(x) {
    # Split the text at <pre> blocks and treat only the parts between them
    pre <- gregexpr("(?s)<pre\\b.*?</pre>", x, perl = TRUE)
    blocks <- regmatches(x, pre)[[1]]
    parts <- regmatches(x, pre, invert = TRUE)[[1]]

    parts <- gsub("\n([ \t]*\n)+", "\n", parts, perl = TRUE)

    # Put the parts and the untouched <pre> blocks together again
    result <- character()
    for (i in seq_along(parts)) {
        result <- c(result, parts[[i]], if (i <= length(blocks)) blocks[[i]])
    }

    paste(result, collapse = "")
}
