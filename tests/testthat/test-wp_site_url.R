test_that("wp_site_url returns the address without trailing slashes", {
    withr::local_envvar(QUARTOWP_URL = "https://example.com")
    expect_equal(wp_site_url(), "https://example.com")

    withr::local_envvar(QUARTOWP_URL = "https://example.com//")
    expect_equal(wp_site_url(), "https://example.com")
})

test_that("wp_site_url keeps a subdirectory of the address", {
    withr::local_envvar(QUARTOWP_URL = "https://example.com/blog/")
    expect_equal(wp_site_url(), "https://example.com/blog")
})

test_that("wp_site_url stops if QUARTOWP_URL is missing", {
    withr::local_envvar(QUARTOWP_URL = NA)
    expect_error(wp_site_url(), "QUARTOWP_URL")
})

test_that("wp_site_url stops if the address has no protocol", {
    withr::local_envvar(QUARTOWP_URL = "example.com")
    expect_error(wp_site_url(), "must start with http")
})

test_that("wp_posts_url stops if QUARTOWP_URL is missing", {
    withr::local_envvar(QUARTOWP_URL = NA)
    expect_error(wp_posts_url(), "QUARTOWP_URL")
})
