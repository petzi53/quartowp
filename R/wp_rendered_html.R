#' Find the already rendered HTML file of a Quarto document
#'
#' Used by [wp_publish()] with `render = FALSE`. The HTML file is expected
#' next to the `.qmd` file, with the same name.
#'
#' @param input Path to a Quarto document.
#'
#' @return The absolute path to the HTML file. Stops with an error if it
#'   does not exist, and warns if it is older than the `.qmd` file.
#'
#' @keywords internal
wp_rendered_html <- function(input) {
    output <- sub("\\.qmd$", ".html", input, ignore.case = TRUE)

    if (!file.exists(output)) {
        stop(
            "No rendered HTML file found: ", output, ". ",
            "Render the document first or use render = TRUE.",
            call. = FALSE
        )
    }

    # An old HTML file would publish an outdated version of the text
    if (file.mtime(output) < file.mtime(input)) {
        warning(
            "The HTML file is older than the Quarto document: ", output, ". ",
            "Render the document again to publish the latest version.",
            call. = FALSE
        )
    }

    normalizePath(output, mustWork = TRUE)
}
