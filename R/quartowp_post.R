#' Create a quartowp_post object
#'
#' @param post The list returned by [wp_post_create()].
#' @param title The title of the post.
#' @param media A data frame of the uploaded images with the columns
#'   `file`, `id` and `source_url`.
#'
#' @return An object of class `quartowp_post`: a list with the elements
#'   `id`, `status`, `link`, `edit_url`, `title` and `media`.
#'
#' @keywords internal
new_quartowp_post <- function(post, title, media) {
    structure(
        list(
            id = post$id,
            status = post$status,
            link = post$link,
            edit_url = post$edit_url,
            title = title,
            media = media
        ),
        class = "quartowp_post"
    )
}

#' Print a quartowp_post
#'
#' Tells whether a draft was created and where to find it.
#'
#' @param x An object of class `quartowp_post`, returned by [wp_publish()].
#' @param ... Not used.
#'
#' @return `x`, invisibly.
#'
#' @keywords internal
#' @export
print.quartowp_post <- function(x, ...) {
    # Values are computed first, because cli interpolates plain names
    title <- x$title
    status <- x$status
    link <- x$link
    edit_url <- x$edit_url
    n_images <- nrow(x$media)

    if (identical(status, "draft")) {
        cli::cli_alert_success("Draft created: {.val {title}}")
    } else {
        cli::cli_alert_warning(
            "WordPress created {.val {title}} with status {.val {status}}, not as a draft."
        )
    }

    cli::cli_text("Images uploaded: {n_images}")
    cli::cli_text("Edit: {.url {edit_url}}")
    if (is.character(link)) {
        cli::cli_text("Preview: {.url {link}}")
    }

    invisible(x)
}
