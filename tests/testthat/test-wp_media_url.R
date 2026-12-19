test_that("wp_media_url builds the media endpoint from the site address", {
    withr::local_envvar(QUARTOWP_URL = "https://example.com/")

    expect_equal(wp_media_url(), "https://example.com/wp-json/wp/v2/media")
})

test_that("wp_media_url stops if the site address is missing", {
    withr::local_envvar(QUARTOWP_URL = NA)

    expect_error(wp_media_url(), "QUARTOWP_URL")
})
