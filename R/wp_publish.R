#' Publish a Quarto document to WordPress as a draft
#'
#' Renders a Quarto document (or uses its already rendered HTML), uploads
#' the images to the WordPress media library, and creates a WordPress
#' **draft** from the title and the text. Nothing is ever published:
#' the post status is always `"draft"`. By default, the source code of
#' executed code cells is removed and their results (tables, figures, printed
#' output) stay. With `code = TRUE`, the code is kept as well.
#'
#' The code is taken over as the HTML Quarto wrote it, except for the copy
#' buttons, which need Quarto's scripts. Quarto's styles are not sent either,
#' so syntax highlighting and folded code may look different in WordPress,
#' depending on your theme.
#'
#' Images are uploaded before the draft is created. If something fails
#' during the upload, images uploaded so far stay in the media library, but
#' no draft is created.
#'
#' The site address and the credentials are read from the environment
#' variables `QUARTOWP_URL`, `QUARTOWP_USER` and `QUARTOWP_APP_PASSWORD`.
#'
#' @param input Path to a Quarto document. If `NULL`, the active source
#'   document in RStudio or Positron is used.
#' @param render If `TRUE`, the document is rendered with Quarto first. If
#'   `FALSE`, the HTML file next to the `.qmd` file with the same name is
#'   used. A warning is given if it is older than the `.qmd` file.
#' @param code If `TRUE`, the source code of executed code cells stays in the
#'   post. If `FALSE` (the default), only their results are kept.
#'
#' @return An object of class `quartowp_post`, invisibly. It is a list with
#'   the elements `id`, `status`, `link` (preview), `edit_url` (editor in the
#'   WordPress dashboard), `title`, and `media` (a data frame of the uploaded
#'   images). Printing it tells you whether a draft was created and where to
#'   find it.
#' @export
wp_publish <- function(input = NULL, render = TRUE, code = FALSE) {

    # If no input is supplied, use the active source document
    if (is.null(input)) {
        input <- wp_active_file()
    }

    # Check that the input file exists.
    if (!file.exists(input)) {
        stop(
            "Input file does not exist: ",
            input,
            call. = FALSE
        )
    }

    # Check that the input file is a Quarto document.
    if (!grepl("\\.qmd$", input, ignore.case = TRUE)) {
        stop(
            "Input file must be a Quarto (.qmd) document.",
            call. = FALSE
        )
    }

    if (!is.logical(render) || length(render) != 1 || is.na(render)) {
        stop("`render` must be TRUE or FALSE.", call. = FALSE)
    }

    if (!is.logical(code) || length(code) != 1 || is.na(code)) {
        stop("`code` must be TRUE or FALSE.", call. = FALSE)
    }

    # Fail early on missing settings, before rendering and uploading
    wp_site_url()
    wp_credentials()

    if (render) {
        cli::cli_alert_info("Rendering the Quarto document")
        rendered <- quarto_render(input)
    } else {
        rendered <- wp_rendered_html(input)
    }

    title <- html_title(rendered)

    # Unless it is kept, code is removed first, so that no image of removed
    # code is uploaded
    html <- html_read(rendered, code = code)

    # Check all image files before the first upload
    paths <- html_image_paths(html, dirname(rendered))

    media <- wp_upload_images(paths)

    # Point the images in the text to the uploaded files
    urls <- media$source_url
    names(urls) <- names(paths)
    html_replace_images(html, urls)

    content <- html_content(html)

    # The status is fixed: quartowp creates drafts only
    data <- wp_post_data(title, content, "draft")

    cli::cli_alert_info("Creating the draft in WordPress")
    post <- wp_post_create(data)

    result <- new_quartowp_post(post, title, media)

    invisible(result)
}

#' Upload several image files to WordPress
#'
#' @param paths A named character vector of file paths, see
#'   [html_image_paths()].
#'
#' @return A data frame with one row per image and the columns `file`,
#'   `id` and `source_url`, in the order of `paths`.
#'
#' @keywords internal
wp_upload_images <- function(paths) {
    n_images <- length(paths)
    uploads <- vector("list", n_images)

    for (i in seq_len(n_images)) {
        file_name <- basename(paths[[i]])
        cli::cli_alert_info("Uploading image {i} of {n_images}: {file_name}")

        uploads[[i]] <- tryCatch(
            wp_upload_media(paths[[i]]),
            error = function(cnd) {
                n_done <- i - 1
                stop(
                    "Could not upload ", file_name, " (", n_done, " of ",
                    n_images, " images uploaded before). ",
                    conditionMessage(cnd),
                    call. = FALSE
                )
            }
        )
    }

    data.frame(
        file = unname(paths),
        id = vapply(uploads, function(upload) as.integer(upload$id), integer(1)),
        source_url = vapply(
            uploads,
            function(upload) upload$source_url,
            character(1)
        ),
        stringsAsFactors = FALSE
    )
}
