#' Build a request that creates a WordPress post
#'
#' Builds the httr2 request but does not send it. Sending is done by
#' [wp_send_request()].
#'
#' @param url REST endpoint for posts, see [wp_posts_url()].
#' @param credentials List with `username` and `password`, see
#'   [wp_credentials()].
#' @param data Post data as a list, see [wp_post_data()].
#'
#' @return An httr2 request with basic authentication and a JSON body.
#'
#' @keywords internal
wp_post_request <- function(url, credentials, data) {
    request <- httr2::request(url)
    request <- httr2::req_auth_basic(
        request,
        credentials$username,
        credentials$password
        )
    request <- httr2::req_body_json(
        request,
        data
    )
    request
}
