# All tests use mocked HTTP responses: nothing is sent over the network.

local_wp_environment <- function(env = parent.frame()) {
    withr::local_envvar(
        QUARTOWP_URL = "https://example.com",
        QUARTOWP_USER = "user",
        QUARTOWP_APP_PASSWORD = "secret",
        .local_envir = env
    )
}

# A tiny file with the given name in a temporary folder
local_image <- function(name = "plot-1.png", env = parent.frame()) {
    path <- file.path(withr::local_tempdir(.local_envir = env), name)
    writeBin(as.raw(1:10), path)
    path
}

media_response <- function() {
    httr2::response_json(
        status_code = 201L,
        body = list(
            id = 815L,
            source_url = "https://example.com/wp-content/uploads/plot-1.png"
        )
    )
}

test_that("media_mime_type knows the supported image types", {
    expect_equal(media_mime_type("a.png"), "image/png")
    expect_equal(media_mime_type("a.JPG"), "image/jpeg")
    expect_equal(media_mime_type("dir/a.jpeg"), "image/jpeg")
    expect_equal(media_mime_type("a.gif"), "image/gif")
    expect_equal(media_mime_type("a.webp"), "image/webp")
})

test_that("media_mime_type rejects other types", {
    expect_error(media_mime_type("a.svg"), "Unsupported image type: a.svg")
    expect_error(media_mime_type("a.pdf"), "Unsupported image type")
    expect_error(media_mime_type("png"), "Unsupported image type")
})

test_that("wp_upload_media sends the file and returns id and address", {
    local_wp_environment()
    path <- local_image()

    sent <- NULL
    httr2::local_mocked_responses(function(req) {
        sent <<- req
        media_response()
    })

    result <- wp_upload_media(path)

    expect_equal(sent$url, "https://example.com/wp-json/wp/v2/media")
    expect_equal(httr2::req_get_method(sent), "POST")
    expect_equal(sent$body$data, path)
    expect_equal(sent$body$content_type, "image/png")
    expect_equal(
        sent$headers[["Content-Disposition"]],
        "attachment; filename=\"plot-1.png\""
    )
    expect_in("Authorization", names(sent$headers))

    expect_equal(result$id, 815L)
    expect_equal(
        result$source_url,
        "https://example.com/wp-content/uploads/plot-1.png"
    )
})

test_that("wp_upload_media passes on WordPress errors", {
    local_wp_environment()
    path <- local_image()
    httr2::local_mocked_responses(
        list(
            httr2::response_json(
                status_code = 403L,
                body = list(message = "Sorry, you are not allowed to upload.")
            )
        )
    )

    expect_error(
        wp_upload_media(path),
        "WordPress says: Sorry, you are not allowed to upload."
    )
})

test_that("wp_upload_media stops if the response has no source_url", {
    local_wp_environment()
    path <- local_image()
    httr2::local_mocked_responses(
        list(httr2::response_json(status_code = 201L, body = list(id = 1L)))
    )

    expect_error(wp_upload_media(path), "does not describe an uploaded file")
})

test_that("wp_upload_media sends nothing for a missing or unsupported file", {
    local_wp_environment()
    httr2::local_mocked_responses(function(req) {
        stop("No request must be sent.")
    })

    expect_error(
        wp_upload_media(file.path(withr::local_tempdir(), "gone.png")),
        "Image file not found"
    )
    expect_error(
        wp_upload_media(local_image("drawing.svg")),
        "Unsupported image type"
    )
})
