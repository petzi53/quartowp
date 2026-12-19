#' Create a post in WordPress
#'
#' Reads the site address and the credentials from the environment
#' variables, sends the post data to WordPress and returns the most
#' important facts about the new post.
#'
#' @param data Post data as a list, see [wp_post_data()].
#'
#' @return A list with the elements `id`, `status`, `link` (address of the
#'   post or its preview) and `edit_url` (address of the editor in the
#'   WordPress dashboard).
#'
#' @keywords internal
wp_post_create <- function(data) {
    request <- wp_post_request(
        url = wp_posts_url(),
        credentials = wp_credentials(),
        data = data
    )

    response <- wp_send_request(request)

    wp_post_result(response)
}

#' Extract the facts about a new post from the WordPress response
#'
#' @param response An httr2 response from WordPress after creating a post.
#'
#' @return A list with the elements `id`, `status`, `link` and `edit_url`.
#'
#' @keywords internal
wp_post_result <- function(response) {
    # A success status with a body that is not JSON is unexpected,
    # for example when a proxy answers instead of WordPress
    body <- tryCatch(
        httr2::resp_body_json(response),
        error = function(cnd) NULL
    )

    if (!is.list(body) || is.null(body$id)) {
        stop(
            "WordPress answered, but the response does not describe a post. ",
            "Check in the WordPress dashboard whether a post was created.",
            call. = FALSE
        )
    }

    list(
        id = body$id,
        status = body$status,
        link = body$link,
        edit_url = paste0(
            wp_site_url(),
            "/wp-admin/post.php?post=", body$id, "&action=edit"
        )
    )
}
