#' Unwrap the section elements of rendered Quarto HTML
#'
#' Quarto wraps every heading and its text in a `<section>` element. Many
#' WordPress themes style `section` as a page section with a large vertical
#' padding (Twenty Twenty: `padding: 8rem 0`), which shows up as big gaps
#' between the parts of a post. Posts written in the WordPress editor have no
#' `<section>` elements. This function replaces each `<section>` by its
#' content.
#'
#' The `id` of a section is what internal links point to, and Quarto puts it
#' on the section, not on the heading. It is moved to the first heading
#' inside the section, unless that heading has an `id` of its own. A section
#' without a heading (for example the footnotes) loses its `id`.
#'
#' The document is modified in place, like in [html_remove_code()].
#'
#' @param html An `xml_document` created by `xml2::read_html()`.
#'
#' @return The modified `html` document, invisibly.
#'
#' @keywords internal
html_unwrap_sections <- function(html) {
    sections <- xml2::xml_find_all(html, "//main//section")

    # Work from the innermost section outwards: nested sections come later
    # in document order, so the reversed order never touches a section whose
    # parent was already unwrapped.
    for (section in rev(sections)) {
        id <- xml2::xml_attr(section, "id")

        # Quarto puts the heading first, but any direct heading will do
        heading <- xml2::xml_find_first(
            section,
            "./*[self::h1 or self::h2 or self::h3 or self::h4 or self::h5 or self::h6]"
        )

        if (
            !is.na(id) &&
                inherits(heading, "xml_node") &&
                is.na(xml2::xml_attr(heading, "id"))
        ) {
            xml2::xml_set_attr(heading, "id", id)
        }

        # Move all children (elements and text) in front of the section,
        # then remove the empty section
        for (child in xml2::xml_contents(section)) {
            xml2::xml_add_sibling(section, child, .where = "before", .copy = FALSE)
        }
        xml2::xml_remove(section)
    }

    invisible(html)
}
