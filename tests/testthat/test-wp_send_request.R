# All tests use mocked HTTP responses: nothing is sent over the network.

# A request like the package builds it, with fake credentials
test_request <- function() {
    wp_post_request(
        url = "https://example.com/wp-json/wp/v2/posts",
        credentials = list(username = "user", password = "secret"),
        data = wp_post_data("Test post", "<p>Test</p>", "draft")
    )
}

test_that("wp_send_request returns the response on success", {
    httr2::local_mocked_responses(
        list(httr2::response_json(status_code = 201L, body = list(id = 1L)))
    )

    response <- wp_send_request(test_request())

    expect_s3_class(response, "httr2_response")
    expect_equal(httr2::resp_status(response), 201L)
    expect_equal(httr2::resp_body_json(response)$id, 1L)
})

test_that("wp_send_request sends the request unchanged", {
    sent <- NULL
    httr2::local_mocked_responses(function(req) {
        sent <<- req
        httr2::response_json(status_code = 201L, body = list(id = 1L))
    })

    wp_send_request(test_request())

    expect_equal(httr2::req_get_method(sent), "POST")
    expect_equal(sent$url, "https://example.com/wp-json/wp/v2/posts")
    expect_in("Authorization", names(sent$headers))
})

test_that("wp_send_request explains a 401 error", {
    httr2::local_mocked_responses(
        list(
            httr2::response_json(
                status_code = 401L,
                body = list(
                    code = "rest_cannot_create",
                    message = "Sorry, you are not allowed to create posts."
                )
            )
        )
    )

    # Catch the error once and check its parts
    error <- tryCatch(wp_send_request(test_request()), error = identity)
    message <- conditionMessage(error)

    expect_match(message, "401")
    expect_match(message, "WordPress says: Sorry, you are not allowed")
    expect_match(message, "QUARTOWP_APP_PASSWORD")
})

test_that("wp_send_request explains 403, 404 and 500 errors", {
    httr2::local_mocked_responses(
        list(httr2::response_json(status_code = 403L, body = list(message = "No")))
    )
    expect_error(wp_send_request(test_request()), "security plugin")

    httr2::local_mocked_responses(
        list(httr2::response_json(status_code = 404L, body = list(message = "No")))
    )
    expect_error(wp_send_request(test_request()), "QUARTOWP_URL")

    httr2::local_mocked_responses(
        list(httr2::response_json(status_code = 500L, body = list(message = "No")))
    )
    expect_error(wp_send_request(test_request()), "server error")
})

test_that("wp_send_request handles an error response that is not JSON", {
    html_response <- httr2::response(
        status_code = 403L,
        headers = list(`Content-Type` = "text/html"),
        body = charToRaw("<html><body>Blocked</body></html>")
    )
    httr2::local_mocked_responses(list(html_response))

    expect_error(
        wp_send_request(test_request()),
        "did not send a WordPress error message"
    )
})

test_that("wp_send_request shows braces in WordPress messages literally", {
    httr2::local_mocked_responses(
        list(
            httr2::response_json(
                status_code = 400L,
                body = list(message = "Invalid {parameter}")
            )
        )
    )

    expect_error(wp_send_request(test_request()), "Invalid {parameter}", fixed = TRUE)
})

test_that("wp_send_request reports a connection failure", {
    failure <- structure(
        class = c("httr2_failure", "httr2_error", "error", "condition"),
        list(message = "Failed to perform HTTP request.", call = NULL)
    )
    httr2::local_mocked_responses(function(req) stop(failure))

    expect_error(
        wp_send_request(test_request()),
        "Could not connect to example.com"
    )
})

test_that("wp_status_hint returns NULL for statuses without a hint", {
    expect_null(wp_status_hint(400L))
    expect_match(wp_status_hint(503L), "server error")
})
