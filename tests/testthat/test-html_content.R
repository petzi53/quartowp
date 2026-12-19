test_that("html_content extracts the main content from rendered HTML", {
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
            '<section id="first-section" class="level2">',
            "<h2>Test heading</h2>",
            "<p>Test paragraph.</p>",
            "</section>",
            "</main>",
            "</body>",
            "</html>"
        ),
        html
    )

    result <- html_content(html_read(html))

    expect_type(result, "character")
    # The section id moved to the heading, the section itself is gone
    expect_match(result, '<h2 id="first-section">Test heading</h2>', fixed = TRUE)
    expect_match(result, "<p>Test paragraph.</p>", fixed = TRUE)
    expect_false(grepl("<section", result, fixed = TRUE))

    expect_false(grepl("Test title", result, fixed = TRUE))
    expect_false(grepl("<html>", result, fixed = TRUE))
    expect_false(grepl("<head>", result, fixed = TRUE))
})

test_that("html_content keeps tables, also when their code is removed", {
    html <- tempfile(fileext = ".html")

    # Table as Quarto renders it: inside a cell, after the folded code
    writeLines(
        c(
            "<!DOCTYPE html>",
            "<html>",
            "<head><title>Test</title></head>",
            "<body>",
            "<main>",
            "<header><h1 class=\"title\">Test title</h1></header>",
            "<p>Text before the table.</p>",
            "<div id=\"tbl-cars\" class=\"quarto-float\">",
            "<div class=\"cell\">",
            "<details class=\"code-fold\">",
            "<summary>Show the code</summary>",
            "<div class=\"sourceCode cell-code\"><pre><code>knitr::kable(cars)</code></pre></div>",
            "</details>",
            "<div class=\"cell-output-display\">",
            "<table class=\"caption-top table table-sm table-striped small\">",
            "<caption>Cars</caption>",
            "<thead><tr><th>speed</th><th>dist</th></tr></thead>",
            "<tbody><tr><td>4</td><td>2</td></tr>",
            "<tr><td>7</td><td>4</td></tr></tbody>",
            "</table>",
            "</div>",
            "</div>",
            "</div>",
            "</main>",
            "</body>",
            "</html>"
        ),
        html
    )

    result <- html_content(html_read(html))
    parsed <- xml2::read_html(result)

    # The table is complete: caption, header cells, body rows and cells
    expect_length(xml2::xml_find_all(parsed, "//table"), 1)
    expect_length(xml2::xml_find_all(parsed, "//table/caption"), 1)
    expect_length(xml2::xml_find_all(parsed, "//thead//th"), 2)
    expect_length(xml2::xml_find_all(parsed, "//tbody/tr"), 2)
    expect_length(xml2::xml_find_all(parsed, "//tbody//td"), 4)

    # The Bootstrap classes stay unchanged (decision for stage 5)
    expect_match(
        result,
        '<table class="caption-top table table-sm table-striped small">',
        fixed = TRUE
    )

    # The code is gone, the text around the table stays
    expect_false(grepl("knitr::kable", result, fixed = TRUE))
    expect_match(result, "Text before the table.", fixed = TRUE)
})

test_that("html_content turns a changed document into the post content", {
    html <- tempfile(fileext = ".html")

    writeLines(
        c(
            "<html><body><main>",
            "<header><h1 class=\"title\">Test title</h1></header>",
            "<p>Text.</p>",
            "<p><img src=\"plot.png\"></p>",
            "</main></body></html>"
        ),
        html
    )

    doc <- html_read(html)
    html_replace_images(doc, c("plot.png" = "https://wp.example/plot.png"))
    result <- html_content(doc)

    # Changes made after reading end up in the content
    expect_match(result, 'src="https://wp.example/plot.png"', fixed = TRUE)
    expect_false(grepl('src="plot.png"', result, fixed = TRUE))
})

test_that("html_content leaves no blank lines after code was removed", {
    html <- tempfile(fileext = ".html")

    writeLines(
        c(
            "<html><body><main>",
            '<div class="cell">',
            '<div class="sourceCode cell-code"><pre><code>x <- 1</code></pre></div>',
            '<div class="cell-output-display"><p>Result</p></div>',
            "</div>",
            "</main></body></html>"
        ),
        html
    )

    result <- html_content(html_read(html))

    expect_match(result, "Result", fixed = TRUE)
    expect_false(grepl("\n\n", result, fixed = TRUE))
})

test_that("html_collapse_blank_lines replaces blank lines by one line break", {
    expect_equal(
        html_collapse_blank_lines("<p>a</p>\n\n\n<p>b</p>"),
        "<p>a</p>\n<p>b</p>"
    )
    # Lines with only spaces or tabs count as blank
    expect_equal(
        html_collapse_blank_lines("<p>a</p>\n \t\n<p>b</p>"),
        "<p>a</p>\n<p>b</p>"
    )
    # Single line breaks stay
    expect_equal(
        html_collapse_blank_lines("<p>a</p>\n<p>b</p>"),
        "<p>a</p>\n<p>b</p>"
    )
})

test_that("html_collapse_blank_lines keeps blank lines inside <pre>", {
    x <- "<p>a</p>\n\n<pre>x\n\n\ny</pre>\n\n<pre class=\"r\">p\n\nq</pre>\n\n<p>b</p>"

    expect_equal(
        html_collapse_blank_lines(x),
        "<p>a</p>\n<pre>x\n\n\ny</pre>\n<pre class=\"r\">p\n\nq</pre>\n<p>b</p>"
    )
})

test_that("html_collapse_blank_lines handles empty text and text without <pre>", {
    expect_equal(html_collapse_blank_lines(""), "")
    expect_equal(html_collapse_blank_lines("<p>a</p>"), "<p>a</p>")
})
