# All tests use mocked HTTP responses: nothing is sent over the network.
# Quarto is not run either: the rendered HTML is written by the tests.

# Write a .qmd file and the HTML file Quarto would render from it.
# The HTML file is newer than the .qmd file, as after a normal rendering.
local_post_files <- function(body = "<p>Hello</p>", env = parent.frame()) {
    dir <- withr::local_tempdir(.local_envir = env)

    qmd <- file.path(dir, "post.qmd")
    writeLines(c("---", "title: My Test Article", "---"), qmd)
    Sys.setFileTime(qmd, Sys.time() - 60)

    writeLines(
        c(
            "<html><body><main>",
            '<header><h1 class="title">My Test Article</h1></header>',
            body,
            "</main></body></html>"
        ),
        file.path(dir, "post.html")
    )

    qmd
}

# Answer media uploads and post creation like WordPress, and keep the
# requests for inspection
local_wordpress <- function(env = parent.frame()) {
    state <- new.env()
    state$requests <- list()

    httr2::local_mocked_responses(
        function(req) {
            state$requests[[length(state$requests) + 1]] <- req
            if (grepl("/media$", req$url)) media_response() else draft_response()
        },
        env = env
    )

    state
}

test_that("wp_publish rejects a nonexistent file", {
    expect_error(
        wp_publish("does-not-exist.qmd"),
        "Input file does not exist"
    )
})

test_that("wp_publish rejects non-Quarto files", {
    file <- tempfile(fileext = ".txt")
    file.create(file)

    expect_error(
        wp_publish(file),
        "Input file must be a Quarto"
    )
})

test_that("wp_publish rejects an invalid render argument", {
    qmd <- local_post_files()

    expect_error(wp_publish(qmd, render = "yes"), "must be TRUE or FALSE")
    expect_error(wp_publish(qmd, render = NA), "must be TRUE or FALSE")
})

test_that("wp_publish has no status argument: it creates drafts only", {
    qmd <- local_post_files()

    expect_error(wp_publish(qmd, status = "publish"), "unused argument")
})

test_that("wp_publish stops before any work if settings are missing", {
    qmd <- local_post_files()
    withr::local_envvar(
        QUARTOWP_URL = NA,
        QUARTOWP_USER = NA,
        QUARTOWP_APP_PASSWORD = NA
    )
    httr2::local_mocked_responses(function(req) {
        stop("No request must be sent.")
    })
    local_mocked_bindings(
        quarto_render = function(file) stop("Quarto must not run.")
    )

    expect_error(wp_publish(qmd), "QUARTOWP_URL")
})

test_that("wp_publish creates a draft from the rendered HTML", {
    local_wp_environment()
    qmd <- local_post_files("<p>Hello</p>")
    wordpress <- local_wordpress()

    result <- suppressMessages(
        expect_invisible(wp_publish(qmd, render = FALSE))
    )

    expect_s3_class(result, "quartowp_post")
    expect_equal(result$id, 4711L)
    expect_equal(result$status, "draft")
    expect_equal(result$title, "My Test Article")
    expect_equal(
        result$edit_url,
        "https://example.com/wp-admin/post.php?post=4711&action=edit"
    )
    expect_equal(nrow(result$media), 0)

    # One request only, and it is a draft with title and content
    expect_length(wordpress$requests, 1)
    sent <- wordpress$requests[[1]]
    expect_equal(sent$url, "https://example.com/wp-json/wp/v2/posts")
    expect_equal(sent$body$data$title, "My Test Article")
    expect_equal(sent$body$data$status, "draft")
    expect_match(sent$body$data$content, "<p>Hello</p>", fixed = TRUE)
})

test_that("wp_publish renders the document if render is TRUE", {
    local_wp_environment()
    qmd <- local_post_files()
    wordpress <- local_wordpress()

    rendered_file <- NULL
    local_mocked_bindings(
        quarto_render = function(file) {
            rendered_file <<- file
            normalizePath(sub("\\.qmd$", ".html", file))
        }
    )

    result <- suppressMessages(wp_publish(qmd))

    expect_equal(rendered_file, qmd)
    expect_equal(result$title, "My Test Article")
})

test_that("wp_publish uploads images and points the text to them", {
    local_wp_environment()
    qmd <- local_post_files('<p><img src="post_files/plot-1.png"></p>')
    image <- file.path(dirname(qmd), "post_files", "plot-1.png")
    dir.create(dirname(image))
    writeBin(as.raw(1:10), image)
    wordpress <- local_wordpress()

    result <- suppressMessages(wp_publish(qmd, render = FALSE))

    # First the upload, then the draft
    expect_length(wordpress$requests, 2)
    expect_equal(
        wordpress$requests[[1]]$url,
        "https://example.com/wp-json/wp/v2/media"
    )
    expect_equal(
        wordpress$requests[[2]]$url,
        "https://example.com/wp-json/wp/v2/posts"
    )

    content <- wordpress$requests[[2]]$body$data$content
    expect_match(
        content,
        'src="https://example.com/wp-content/uploads/plot-1.png"',
        fixed = TRUE
    )
    expect_false(grepl("post_files/plot-1.png", content, fixed = TRUE))

    expect_equal(nrow(result$media), 1)
    expect_equal(result$media$id, 815L)
    expect_equal(
        result$media$source_url,
        "https://example.com/wp-content/uploads/plot-1.png"
    )
})

test_that("wp_publish creates no draft if an upload fails", {
    local_wp_environment()
    qmd <- local_post_files('<p><img src="plot-1.png"></p>')
    writeBin(as.raw(1:10), file.path(dirname(qmd), "plot-1.png"))

    sent_urls <- character()
    httr2::local_mocked_responses(function(req) {
        sent_urls <<- c(sent_urls, req$url)
        httr2::response_json(
            status_code = 403L,
            body = list(message = "Sorry, you are not allowed to upload.")
        )
    })

    expect_error(
        suppressMessages(wp_publish(qmd, render = FALSE)),
        "Could not upload plot-1.png \\(0 of 1 images uploaded before\\)"
    )
    expect_equal(sent_urls, "https://example.com/wp-json/wp/v2/media")
})

test_that("wp_publish sends nothing if an image file is missing", {
    local_wp_environment()
    qmd <- local_post_files('<p><img src="gone.png"></p>')
    httr2::local_mocked_responses(function(req) {
        stop("No request must be sent.")
    })

    expect_error(
        suppressMessages(wp_publish(qmd, render = FALSE)),
        "Image file not found: gone.png"
    )
})

test_that("wp_publish uploads several images and keeps each in its place", {
    local_wp_environment()
    body <- c(
        '<p><img src="post_files/a.png"></p>',
        '<p>Text between the images.</p>',
        '<p><img src="post_files/b.png"></p>',
        # The same file twice must be uploaded only once
        '<p><img src="post_files/a.png"></p>',
        '<p><img src="https://example.org/external.png"></p>'
    )
    qmd <- local_post_files(body)
    dir.create(file.path(dirname(qmd), "post_files"))
    for (name in c("a.png", "b.png")) {
        writeBin(as.raw(1:10), file.path(dirname(qmd), "post_files", name))
    }

    # Each upload gets its own id and address, derived from the file name
    sent <- list()
    httr2::local_mocked_responses(function(req) {
        sent[[length(sent) + 1]] <<- req
        if (!grepl("/media$", req$url)) {
            return(draft_response())
        }
        name <- sub('^.*filename="(.*)"$', "\\1",
                    req$headers[["Content-Disposition"]])
        httr2::response_json(
            status_code = 201L,
            body = list(
                id = if (name == "a.png") 1L else 2L,
                source_url = paste0("https://example.com/wp-content/uploads/", name)
            )
        )
    })

    result <- suppressMessages(wp_publish(qmd, render = FALSE))

    # Two uploads (not three), then the draft
    urls <- vapply(sent, function(req) req$url, character(1))
    expect_equal(
        urls,
        c(rep("https://example.com/wp-json/wp/v2/media", 2),
          "https://example.com/wp-json/wp/v2/posts")
    )
    expect_equal(basename(result$media$file), c("a.png", "b.png"))
    expect_equal(result$media$id, 1:2)

    content <- sent[[3]]$body$data$content
    pos_a <- gregexpr("uploads/a.png", content, fixed = TRUE)[[1]]
    pos_b <- gregexpr("uploads/b.png", content, fixed = TRUE)[[1]]
    expect_length(pos_a, 2)
    expect_length(pos_b, 1)
    # Order in the text is kept: a, b, a
    expect_equal(order(c(pos_a, pos_b)), c(1, 3, 2))
    expect_false(grepl("post_files/", content, fixed = TRUE))
    # External images are not touched
    expect_match(content, 'src="https://example.org/external.png"', fixed = TRUE)
})

test_that("wp_publish keeps tables and leaves out the code", {
    local_wp_environment()
    body <- c(
        '<div class="cell">',
        '<div class="sourceCode cell-code"><pre>secret_code()</pre></div>',
        # An image that belongs to removed code must not be looked for
        '<div class="sourceCode cell-code"><img src="removed.png"></div>',
        '<div class="cell-output-display">',
        '<table class="table"><tr><th>x</th></tr><tr><td>42</td></tr></table>',
        "</div>",
        "</div>"
    )
    qmd <- local_post_files(body)
    wordpress <- local_wordpress()

    result <- suppressMessages(wp_publish(qmd, render = FALSE))

    # No upload: the only image was part of the removed code
    expect_length(wordpress$requests, 1)
    expect_equal(nrow(result$media), 0)

    content <- wordpress$requests[[1]]$body$data$content
    expect_match(content, "<table", fixed = TRUE)
    expect_match(content, "<td>42</td>", fixed = TRUE)
    expect_false(grepl("secret_code", content, fixed = TRUE))
    expect_false(grepl("removed.png", content, fixed = TRUE))
})

test_that("wp_publish rejects an invalid code argument", {
    qmd <- local_post_files()

    expect_error(wp_publish(qmd, code = "yes"), "must be TRUE or FALSE")
    expect_error(wp_publish(qmd, code = NA), "must be TRUE or FALSE")
})

test_that("wp_publish keeps the code if code is TRUE", {
    local_wp_environment()
    body <- c(
        '<div class="cell">',
        '<div class="sourceCode cell-code"><pre><code>shown_code()</code></pre></div>',
        '<button class="code-copy-button"><i class="bi"></i></button>',
        '<div class="cell-output-display"><p>Result</p></div>',
        "</div>"
    )
    qmd <- local_post_files(body)
    wordpress <- local_wordpress()

    suppressMessages(wp_publish(qmd, render = FALSE, code = TRUE))

    content <- wordpress$requests[[1]]$body$data$content
    expect_match(content, "shown_code()", fixed = TRUE)
    expect_match(content, "Result", fixed = TRUE)
    expect_false(grepl("<button", content, fixed = TRUE))
})

test_that("wp_publish uploads images of kept code, but not of removed code", {
    local_wp_environment()
    body <- '<div class="sourceCode cell-code"><p><img src="in-code.png"></p></div>'
    qmd <- local_post_files(body)
    writeBin(as.raw(1:10), file.path(dirname(qmd), "in-code.png"))

    wordpress <- local_wordpress()
    suppressMessages(wp_publish(qmd, render = FALSE))
    # Code removed: only the draft is created
    expect_length(wordpress$requests, 1)

    wordpress <- local_wordpress()
    suppressMessages(wp_publish(qmd, render = FALSE, code = TRUE))
    # Code kept: the image is uploaded first
    expect_length(wordpress$requests, 2)
})

test_that("wp_publish reports a draft that WordPress rejects", {
    local_wp_environment()
    qmd <- local_post_files()
    sent_urls <- character()
    httr2::local_mocked_responses(function(req) {
        sent_urls <<- c(sent_urls, req$url)
        httr2::response_json(
            status_code = 403L,
            body = list(message = "Sorry, you are not allowed to create posts.")
        )
    })

    # The message tells what WordPress said, and no result is returned
    expect_error(
        suppressMessages(wp_publish(qmd, render = FALSE)),
        "not allowed to create posts"
    )
    expect_equal(sent_urls, "https://example.com/wp-json/wp/v2/posts")
})

test_that("wp_publish uses the active document if input is NULL", {
    local_wp_environment()
    qmd <- local_post_files()
    wordpress <- local_wordpress()
    local_mocked_bindings(
        editor_context = function() {
            list(path = qmd, contents = readLines(qmd))
        }
    )

    result <- suppressMessages(wp_publish(render = FALSE))

    expect_s3_class(result, "quartowp_post")
})

test_that("wp_rendered_html finds the HTML file next to the .qmd file", {
    qmd <- local_post_files()

    expect_equal(
        wp_rendered_html(qmd),
        normalizePath(sub("\\.qmd$", ".html", qmd))
    )
})

test_that("wp_rendered_html stops if there is no HTML file", {
    qmd <- local_post_files()
    unlink(sub("\\.qmd$", ".html", qmd))

    expect_error(wp_rendered_html(qmd), "No rendered HTML file found")
})

test_that("wp_rendered_html warns if the HTML file is older", {
    qmd <- local_post_files()
    Sys.setFileTime(sub("\\.qmd$", ".html", qmd), Sys.time() - 3600)

    expect_warning(wp_rendered_html(qmd), "older than the Quarto document")
})

test_that("wp_active_file returns the path of a saved document", {
    qmd <- local_post_files()
    local_mocked_bindings(
        editor_context = function() list(path = qmd, contents = readLines(qmd))
    )

    expect_equal(wp_active_file(), qmd)
})

test_that("wp_active_file ignores empty lines at the end", {
    qmd <- local_post_files()
    local_mocked_bindings(
        editor_context = function() {
            list(path = qmd, contents = c(readLines(qmd), "", ""))
        }
    )

    expect_no_warning(wp_active_file())
})

test_that("wp_active_file warns about unsaved changes", {
    qmd <- local_post_files()
    local_mocked_bindings(
        editor_context = function() {
            list(path = qmd, contents = c(readLines(qmd), "New line."))
        }
    )

    expect_warning(wp_active_file(), "unsaved changes")
})

test_that("wp_active_file stops without a usable document", {
    local_mocked_bindings(editor_context = function() NULL)
    expect_error(wp_active_file(), "no active source document")

    local_mocked_bindings(
        editor_context = function() list(path = "", contents = "x")
    )
    expect_error(wp_active_file(), "not saved yet")
})

test_that("print.quartowp_post tells where to find the draft", {
    post <- new_quartowp_post(
        list(
            id = 4711L,
            status = "draft",
            link = "https://example.com/?p=4711",
            edit_url = "https://example.com/wp-admin/post.php?post=4711&action=edit"
        ),
        title = "My {Test} Article",
        media = data.frame(file = character(), id = integer(),
                           source_url = character())
    )

    out <- cli::cli_fmt(print(post))

    expect_match(out[[1]], "Draft created", fixed = TRUE)
    expect_match(out[[1]], "My {Test} Article", fixed = TRUE)
    expect_match(paste(out, collapse = "\n"), "post=4711&action=edit", fixed = TRUE)
    expect_identical(withVisible(suppressMessages(print(post)))$visible, FALSE)
})

test_that("print.quartowp_post warns if the post is not a draft", {
    post <- new_quartowp_post(
        list(id = 1L, status = "publish", link = NULL, edit_url = "https://example.com/e"),
        title = "Title",
        media = data.frame(file = character(), id = integer(),
                           source_url = character())
    )

    out <- cli::cli_fmt(print(post))

    expect_match(out[[1]], "not as a draft", fixed = TRUE)
})
