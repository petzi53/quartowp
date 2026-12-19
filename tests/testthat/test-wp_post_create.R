# All tests use mocked HTTP responses: nothing is sent over the network.

# Fake WordPress answer for a newly created draft
draft_response <- function() {
    httr2::response_json(
        status_code = 201L,
        body = list(
            id = 4711L,
            status = "draft",
            link = "https://example.com/?p=4711"
        )
    )
}

local_wp_environment <- function(env = parent.frame()) {
    withr::local_envvar(
        QUARTOWP_URL = "https://example.com",
        QUARTOWP_USER = "user",
        QUARTOWP_APP_PASSWORD = "secret",
        .local_envir = env
    )
}

test_that("wp_post_result extracts id, status, link and edit address", {
    withr::local_envvar(QUARTOWP_URL = "https://example.com/")

    result <- wp_post_result(draft_response())

    expect_equal(result$id, 4711L)
    expect_equal(result$status, "draft")
    expect_equal(result$link, "https://example.com/?p=4711")
    expect_equal(
        result$edit_url,
        "https://example.com/wp-admin/post.php?post=4711&action=edit"
    )
})

test_that("wp_post_result stops if the response does not describe a post", {
    withr::local_envvar(QUARTOWP_URL = "https://example.com")

    html_ok <- httr2::response(
        status_code = 200L,
        headers = list(`Content-Type` = "text/html"),
        body = charToRaw("<html>Hello</html>")
    )
    expect_error(wp_post_result(html_ok), "does not describe a post")

    json_without_id <- httr2::response_json(
        status_code = 200L,
        body = list(message = "ok")
    )
    expect_error(wp_post_result(json_without_id), "does not describe a post")
})

test_that("wp_post_create sends the post data and returns the result", {
    local_wp_environment()

    sent <- NULL
    httr2::local_mocked_responses(function(req) {
        sent <<- req
        draft_response()
    })

    data <- wp_post_data("My title", "<p>My text</p>", "draft")
    result <- wp_post_create(data)

    expect_equal(sent$url, "https://example.com/wp-json/wp/v2/posts")
    expect_equal(httr2::req_get_method(sent), "POST")
    expect_equal(sent$body$data, data)
    expect_in("Authorization", names(sent$headers))

    expect_equal(result$id, 4711L)
    expect_match(result$edit_url, "post=4711&action=edit", fixed = TRUE)
})

test_that("wp_post_create passes on WordPress errors", {
    local_wp_environment()
    httr2::local_mocked_responses(
        list(
            httr2::response_json(
                status_code = 401L,
                body = list(message = "Invalid credentials.")
            )
        )
    )

    data <- wp_post_data("My title", "<p>My text</p>", "draft")

    expect_error(wp_post_create(data), "WordPress says: Invalid credentials.")
})

test_that("wp_post_create sends nothing if the credentials are missing", {
    withr::local_envvar(
        QUARTOWP_URL = "https://example.com",
        QUARTOWP_USER = NA,
        QUARTOWP_APP_PASSWORD = NA
    )
    httr2::local_mocked_responses(function(req) {
        stop("No request must be sent.")
    })

    data <- wp_post_data("My title", "<p>My text</p>", "draft")

    expect_error(wp_post_create(data), "Authentication values missing")
})
