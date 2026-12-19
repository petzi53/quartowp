#' Find the images in the content of rendered Quarto HTML
#'
#' Returns the `<img>` elements that belong to the post content. This is
#' the same part of the document that [html_content()] keeps: everything in
#' `<main>` except the title block (`<header>`).
#'
#' @param html An `xml_document` created by `xml2::read_html()`.
#'
#' @return An `xml_nodeset` with the `<img>` elements.
#'
#' @keywords internal
html_content_images <- function(html) {
    xml2::xml_find_all(html, "//main/*[not(self::header)]//img")
}

#' Find the local image files used in rendered Quarto HTML
#'
#' Relative `src` paths are resolved against the folder of the HTML file.
#' Images with an address (`http://`, `https://`, `//`) are left alone: they
#' are already reachable on the web and need no upload. Images embedded in
#' the HTML as data URIs (`embed-resources: true`) are not supported in
#' version 1 and stop with an error. All files are checked before the first
#' upload, so a problem with the last image does not leave half of the
#' images in the media library.
#'
#' @param html An `xml_document` created by `xml2::read_html()`.
#' @param dir Folder of the rendered HTML file.
#'
#' @return A named character vector. The values are the absolute paths of
#'   the image files, the names are the `src` values as they appear in the
#'   HTML (needed by [html_replace_images()]). Each file appears once. The
#'   vector is empty if the content has no local images.
#'
#' @keywords internal
html_image_paths <- function(html, dir) {
    images <- html_content_images(html)
    src <- xml2::xml_attr(images, "src")
    src <- unique(src[!is.na(src)])

    if (any(grepl("^data:", src))) {
        stop(
            "The HTML embeds its images (embed-resources: true). ",
            "This is not supported. Set embed-resources to false and ",
            "render the document again.",
            call. = FALSE
        )
    }

    # A scheme such as "https:" or a leading "//" marks an external address
    local <- src[!grepl("^([a-z][a-z0-9+.-]*:|//)", src, ignore.case = TRUE)]

    # Quarto percent-encodes special characters (for example spaces) in src
    files <- normalizePath(
        file.path(dir, xml2::url_unescape(local)),
        mustWork = FALSE
    )
    names(files) <- local

    missing <- files[!file.exists(files)]
    if (length(missing) > 0) {
        stop(
            "Image file not found: ",
            paste(names(missing), collapse = ", "),
            ". It is expected relative to ", dir, ".",
            call. = FALSE
        )
    }

    # Check the file types now, so that no upload starts in vain
    for (file in files) {
        media_mime_type(file)
    }

    files
}

#' Replace the image addresses in rendered Quarto HTML
#'
#' The document is modified in place, like in [html_remove_code()].
#' Images whose `src` is not among the names of `urls` (for example images
#' on external sites) stay unchanged.
#'
#' @param html An `xml_document` created by `xml2::read_html()`.
#' @param urls A named character vector. The names are the old `src` values,
#'   the values are the new addresses (the `source_url` from WordPress).
#'
#' @return The modified `html` document, invisibly.
#'
#' @keywords internal
html_replace_images <- function(html, urls) {
    images <- html_content_images(html)
    src <- xml2::xml_attr(images, "src")

    # Only touch images that were uploaded
    hit <- !is.na(src) & src %in% names(urls)

    xml2::xml_set_attr(images[hit], "src", unname(urls[src[hit]]))

    invisible(html)
}
