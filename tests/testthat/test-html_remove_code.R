test_that("xpath_has_class matches whole class names only", {
    html <- xml2::read_html(
        '<div class="cell-code-extra">a</div><div class="x cell-code y">b</div>'
    )

    nodes <- xml2::xml_find_all(
        html,
        paste0("//", xpath_has_class("div", "cell-code"))
    )

    expect_length(nodes, 1)
    expect_equal(xml2::xml_text(nodes), "b")
})

test_that("html_remove_code removes plain executed code and keeps output", {
    html <- xml2::read_html(
        paste0(
            '<div class="cell">',
            '<div class="sourceCode cell-code"><pre>x <- 1</pre></div>',
            '<div class="cell-output"><pre>[1] 1</pre></div>',
            "</div>"
        )
    )

    html_remove_code(html)
    result <- as.character(html)

    expect_false(grepl("x <- 1", result, fixed = TRUE))
    expect_match(result, "[1] 1", fixed = TRUE)
})

test_that("html_remove_code removes folded code including <details>", {
    html <- xml2::read_html(
        paste0(
            '<div class="cell"><details class="code-fold">',
            "<summary>Code</summary>",
            '<div class="code-copy-outer-scaffold">',
            '<div class="sourceCode cell-code"><pre>x <- 1</pre></div>',
            '<button class="code-copy-button"></button>',
            "</div></details>",
            '<div class="cell-output"><pre>[1] 1</pre></div></div>'
        )
    )

    html_remove_code(html)
    result <- as.character(html)

    expect_false(grepl("x <- 1", result, fixed = TRUE))
    expect_false(grepl("<details", result, fixed = TRUE))
    expect_false(grepl("<summary", result, fixed = TRUE))
    expect_false(grepl("code-copy-button", result, fixed = TRUE))
    expect_match(result, "[1] 1", fixed = TRUE)
})

test_that("html_remove_code removes the copy container without <details>", {
    html <- xml2::read_html(
        paste0(
            '<div class="code-copy-outer-scaffold">',
            '<div class="sourceCode cell-code"><pre>x <- 1</pre></div>',
            '<button class="code-copy-button"></button>',
            "</div>"
        )
    )

    html_remove_code(html)
    result <- as.character(html)

    expect_false(grepl("x <- 1", result, fixed = TRUE))
    expect_false(grepl("code-copy-button", result, fixed = TRUE))
})

test_that("html_remove_code keeps static code blocks from the text", {
    html <- xml2::read_html(
        paste0(
            '<div class="code-copy-outer-scaffold">',
            '<div class="sourceCode"><pre>static_example()</pre></div>',
            "</div>"
        )
    )

    html_remove_code(html)

    expect_match(as.character(html), "static_example()", fixed = TRUE)
})

test_that("html_remove_code works when there is no code at all", {
    html <- xml2::read_html("<main><p>Only text.</p></main>")

    expect_no_error(html_remove_code(html))
    expect_match(as.character(html), "Only text.", fixed = TRUE)
})

test_that("html_content removes executed code but keeps tables and figures", {
    html <- tempfile(fileext = ".html")

    writeLines(
        c(
            "<!DOCTYPE html>",
            "<html>",
            "<head><title>Test</title></head>",
            "<body>",
            '<main class="content" id="quarto-document-content">',
            '<header id="title-block-header">',
            '<h1 class="title">Test title</h1>',
            "</header>",
            "<p>Intro text.</p>",
            '<div class="cell">',
            '<div class="sourceCode cell-code"><pre>secret_code()</pre></div>',
            '<div class="cell-output-display">',
            "<table><tr><td>cell value</td></tr></table>",
            '<img src="fig/plot.png">',
            "</div>",
            "</div>",
            "</main>",
            "</body>",
            "</html>"
        ),
        html
    )

    result <- html_content(html_read(html))

    expect_false(grepl("secret_code()", result, fixed = TRUE))
    expect_match(result, "Intro text.", fixed = TRUE)
    expect_match(result, "<table>", fixed = TRUE)
    expect_match(result, "cell value", fixed = TRUE)
    expect_match(result, "fig/plot.png", fixed = TRUE)
})

test_that("html_remove_copy_buttons removes the buttons and keeps the code", {
    html <- xml2::read_html(paste0(
        "<html><body><main>",
        '<div class="code-copy-outer-scaffold">',
        '<div class="sourceCode cell-code"><pre><code>x <- 1</code></pre></div>',
        '<button title="Copy to Clipboard" class="code-copy-button"><i class="bi"></i></button>',
        "</div>",
        '<button class="code-copy-button-extra">other</button>',
        "</main></body></html>"
    ))

    html_remove_copy_buttons(html)

    expect_length(xml2::xml_find_all(html, "//button[@class = 'code-copy-button']"), 0)
    expect_length(xml2::xml_find_all(html, "//div[contains(@class, 'cell-code')]"), 1)
    # A different class name is not matched
    expect_length(xml2::xml_find_all(html, "//button"), 1)
})
