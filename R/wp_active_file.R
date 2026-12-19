#' Get the context of the active source document
#'
#' A thin wrapper around `rstudioapi`, so that tests can replace it.
#'
#' @return The editor context (a list with `path` and `contents`), or `NULL`
#'   if RStudio or Positron is not available or no document is open.
#'
#' @keywords internal
editor_context <- function() {
    if (!requireNamespace("rstudioapi", quietly = TRUE) ||
        !rstudioapi::isAvailable()) {
        return(NULL)
    }

    # The API fails or returns NULL when no source document is open
    tryCatch(
        rstudioapi::getSourceEditorContext(),
        error = function(cnd) NULL
    )
}

#' Get the path of the active source document
#'
#' Used by [wp_publish()] if no input file is given. Stops if there is no
#' active document or if it was never saved. Warns if the editor contains
#' changes that are not saved yet, because the saved file is what gets
#' rendered.
#'
#' @return The path to the active document.
#'
#' @keywords internal
wp_active_file <- function() {
    context <- editor_context()

    if (is.null(context)) {
        stop(
            "No input file supplied, and RStudio or Positron has no ",
            "active source document.",
            call. = FALSE
        )
    }

    if (!nzchar(context$path)) {
        stop(
            "No input file supplied and the active source document ",
            "is not saved yet.",
            call. = FALSE
        )
    }

    # Compare the editor with the file on disk; empty lines at the end
    # differ between the two without being a real change
    saved <- drop_trailing_blank(
        readLines(context$path, warn = FALSE, encoding = "UTF-8")
    )
    in_editor <- drop_trailing_blank(context$contents)

    if (!identical(saved, in_editor)) {
        warning(
            "The active document has unsaved changes. ",
            "The saved version is used.",
            call. = FALSE
        )
    }

    context$path
}

#' Remove empty lines at the end of a character vector
#'
#' @param lines A character vector with one element per line.
#'
#' @return `lines` without trailing empty strings.
#'
#' @keywords internal
drop_trailing_blank <- function(lines) {
    last_text <- max(c(0L, which(nzchar(lines))))

    lines[seq_len(last_text)]
}
