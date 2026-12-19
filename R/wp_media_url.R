#' Create the WordPress REST endpoint for media
#'
#' @return A character string containing the WordPress REST API endpoint for
#'   the media library.
#' @keywords internal
wp_media_url <- function() {
    rest_endpoint <- "/wp-json/wp/v2/media"

    paste0(wp_site_url(), rest_endpoint)
}
