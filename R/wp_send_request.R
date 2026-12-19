#' Send a request to WordPress
#'
#' Performs an httr2 request and turns failures into error messages that
#' say what went wrong and what to check. There are two kinds of failures:
#'
#' * WordPress answers with an error status (for example 401 or 403).
#'   The error message contains the status, the message sent by WordPress,
#'   and a hint.
#' * WordPress cannot be reached at all (wrong URL, no internet).
#'
#' @param request An httr2 request, for example created by
#'   [wp_post_request()].
#'
#' @return The httr2 response (status 2xx).
#'
#' @keywords internal
wp_send_request <- function(request) {
    # Let httr2 call wp_error_body() to describe error responses
    request <- httr2::req_error(request, body = wp_error_body)

    tryCatch(
        httr2::req_perform(request),
        # httr2_failure: no response at all (connection problem)
        httr2_failure = function(cnd) {
            host <- httr2::url_parse(request$url)$hostname
            reason <- if (is.null(cnd$parent)) {
                conditionMessage(cnd)
            } else {
                conditionMessage(cnd$parent)
            }
            stop(
                "Could not connect to ", host, ". ",
                "Check QUARTOWP_URL and your internet connection. ",
                "(", reason, ")",
                call. = FALSE
            )
        }
    )
}

#' Describe a WordPress error response
#'
#' Used by [wp_send_request()] as the `body` function of
#' `httr2::req_error()`. WordPress sends errors as JSON with a `message`
#' field. Other servers or firewalls may send HTML instead.
#'
#' @param response An httr2 response with an error status.
#'
#' @return A character vector with one line per detail.
#'
#' @keywords internal
wp_error_body <- function(response) {
    # The body may not be JSON (for example an HTML page of a firewall)
    details <- tryCatch(
        httr2::resp_body_json(response),
        error = function(cnd) NULL
    )

    if (is.list(details) && is.character(details$message)) {
        wp_line <- paste0("WordPress says: ", details$message)
    } else {
        wp_line <- "The server did not send a WordPress error message."
    }

    c(wp_line, wp_status_hint(httr2::resp_status(response)))
}

#' Hint for a HTTP error status
#'
#' @param status HTTP status code (integer).
#'
#' @return A character string, or `NULL` if there is no hint.
#'
#' @keywords internal
wp_status_hint <- function(status) {
    if (status == 401) {
        return(paste(
            "Check QUARTOWP_USER and QUARTOWP_APP_PASSWORD.",
            "An application password is needed, not the login password."
        ))
    }
    if (status == 403) {
        return(paste(
            "The user may not be allowed to do this,",
            "or a security plugin or firewall blocks the request."
        ))
    }
    if (status == 404) {
        return("The WordPress REST API was not found. Check QUARTOWP_URL.")
    }
    if (status >= 500) {
        return("WordPress reported a server error. Try again later.")
    }
    NULL
}
