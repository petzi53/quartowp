# Helpers shared by the tests. They only build fake data: nothing here
# sends a request or knows a real host, user or password.

local_wp_environment <- function(env = parent.frame()) {
    withr::local_envvar(
        QUARTOWP_URL = "https://example.com",
        QUARTOWP_USER = "user",
        QUARTOWP_APP_PASSWORD = "secret",
        .local_envir = env
    )
}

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

# Fake WordPress answer for an uploaded image
media_response <- function() {
    httr2::response_json(
        status_code = 201L,
        body = list(
            id = 815L,
            source_url = "https://example.com/wp-content/uploads/plot-1.png"
        )
    )
}
