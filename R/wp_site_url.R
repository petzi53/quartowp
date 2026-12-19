#' Read the address of the WordPress site
#'
#' Reads the environment variable `QUARTOWP_URL`, for example
#' `https://example.com`, and removes trailing slashes. Stops with an error
#' if the variable is missing or does not start with `http://` or
#' `https://`.
#'
#' @return A character string with the site address, without trailing slash.
#'
#' @keywords internal
wp_site_url <- function() {
    site_url <- Sys.getenv("QUARTOWP_URL")

    if (site_url == "") {
        stop(
            "WordPress URL missing. Set the environment variable QUARTOWP_URL.",
            call. = FALSE
        )
    }

    # The address must start with http:// or https://
    if (!grepl("^https?://", site_url)) {
        stop(
            "QUARTOWP_URL must start with http:// or https://",
            call. = FALSE
        )
    }

    # Remove one or more slashes at the end of the address
    sub("/+$", "", site_url)
}
