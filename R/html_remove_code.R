#' Remove executed R code from rendered Quarto HTML
#'
#' Quarto marks the source code of executed code cells with the CSS class
#' `cell-code`. Depending on the options `code-fold` and `code-copy`, this
#' code is wrapped in a `<details>` element or in a copy-button container.
#' This function removes the code together with its wrapper. The results of
#' the code (tables, figures, printed output) are kept. Static code blocks in
#' the text, which have no `cell-code` class, are kept as well.
#'
#' The document is modified in place: `xml2::xml_remove()` changes the
#' parsed document itself and does not create a copy.
#'
#' @param html An `xml_document` created by `xml2::read_html()`.
#'
#' @return The modified `html` document, invisibly.
#'
#' @keywords internal
html_remove_code <- function(html) {
    # Order matters: remove the outermost wrapper first. Nodes that are
    # already gone are then no longer found by the later searches.
    wrappers <- c(
        # Folded code: <details> element around the code
        paste0("//details[.//", xpath_has_class("div", "cell-code"), "]"),
        # Code with copy button: container around the code
        paste0(
            "//", xpath_has_class("div", "code-copy-outer-scaffold"),
            "[.//", xpath_has_class("div", "cell-code"), "]"
        ),
        # Plain code: the code block itself
        paste0("//", xpath_has_class("div", "cell-code"))
    )

    for (xpath in wrappers) {
        nodes <- xml2::xml_find_all(html, xpath)
        xml2::xml_remove(nodes)
    }

    invisible(html)
}

#' Remove the copy buttons of code blocks from rendered Quarto HTML
#'
#' Quarto puts a "copy to clipboard" button after every code block. It needs
#' Quarto's CSS and JavaScript. Without them the button does nothing and may
#' show up as an empty button in WordPress, depending on the theme. The code
#' block itself stays.
#'
#' The document is modified in place, like in [html_remove_code()].
#'
#' @param html An `xml_document` created by `xml2::read_html()`.
#'
#' @return The modified `html` document, invisibly.
#'
#' @keywords internal
html_remove_copy_buttons <- function(html) {
    buttons <- xml2::xml_find_all(
        html,
        paste0("//", xpath_has_class("button", "code-copy-button"))
    )
    xml2::xml_remove(buttons)

    invisible(html)
}

#' Build an XPath expression for an element with a given CSS class
#'
#' XPath has no direct "has class" test. The class attribute is padded
#' with spaces so that `cell-code` does not match, for example,
#' `cell-code-extra`.
#'
#' @param element Name of the HTML element, for example `"div"`.
#' @param class One CSS class name.
#'
#' @return A character string with an XPath expression.
#'
#' @keywords internal
xpath_has_class <- function(element, class) {
    paste0(
        element,
        "[contains(concat(' ', normalize-space(@class), ' '), ' ",
        class,
        " ')]"
    )
}
