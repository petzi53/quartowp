#' Read the WordPress credentials from environment variables
#'
#' Reads the user name from `QUARTOWP_USER` and the application password
#' from `QUARTOWP_APP_PASSWORD`. Stops with an error if one of them is
#' missing. Set them for example in your user-level `.Renviron`
#' (see `usethis::edit_r_environ()`).
#'
#' @return A list with the elements `username` and `password`.
#'
#' @keywords internal
wp_credentials <- function() {

    my_credentials <-  list()
    # Read environment variables
    my_credentials$username <-  Sys.getenv("QUARTOWP_USER")
    my_credentials$password <-  Sys.getenv("QUARTOWP_APP_PASSWORD")

    if (my_credentials$username == "" &&
        my_credentials$password == "")
            stop("Authentication values missing")

    if (my_credentials$username == "")
            stop("WordPress username missing")

    if (my_credentials$password == "")
            stop("WordPress application password missing")

    my_credentials
}

