#' Upload an image to the WordPress media library
#'
#' Sends the file as the raw request body. WordPress takes the file name
#' from the `Content-Disposition` header and the type from `Content-Type`.
#'
#' @param path Path to an image file, see [media_mime_type()] for the
#'   supported types.
#'
#' @return A list with the elements `id` (of the media item) and
#'   `source_url` (address of the uploaded file).
#'
#' @keywords internal
wp_upload_media <- function(path) {
    if (!file.exists(path)) {
        stop("Image file not found: ", path, call. = FALSE)
    }

    type <- media_mime_type(path)
    credentials <- wp_credentials()

    request <- httr2::request(wp_media_url())
    request <- httr2::req_auth_basic(
        request,
        credentials$username,
        credentials$password
    )
    request <- httr2::req_headers(
        request,
        `Content-Disposition` = paste0(
            "attachment; filename=\"", basename(path), "\""
        )
    )
    request <- httr2::req_body_file(request, path, type = type)

    response <- wp_send_request(request)

    # A success status with an unexpected body, for example from a proxy
    body <- tryCatch(
        httr2::resp_body_json(response),
        error = function(cnd) NULL
    )

    if (!is.list(body) || is.null(body$id) || !is.character(body$source_url)) {
        stop(
            "WordPress answered, but the response does not describe an ",
            "uploaded file: ", basename(path), ". ",
            "Check the media library in the WordPress dashboard.",
            call. = FALSE
        )
    }

    list(id = body$id, source_url = body$source_url)
}

#' Find the media type of an image file
#'
#' The type is derived from the file extension. SVG is not supported
#' because WordPress rejects it by default.
#'
#' @param path Path to an image file.
#'
#' @return A character string such as `"image/png"`. Stops with an error
#'   for other file types.
#'
#' @keywords internal
media_mime_type <- function(path) {
    types <- c(
        png = "image/png",
        jpg = "image/jpeg",
        jpeg = "image/jpeg",
        gif = "image/gif",
        webp = "image/webp"
    )

    # Everything after the last dot; empty if the name has no extension
    name <- basename(path)
    extension <- if (grepl("\\.[^.]+$", name)) {
        tolower(sub("^.*\\.", "", name))
    } else {
        ""
    }

    if (!extension %in% names(types)) {
        stop(
            "Unsupported image type: ", basename(path), ". ",
            "Supported are: ", paste(names(types), collapse = ", "), ".",
            call. = FALSE
        )
    }

    types[[extension]]
}
