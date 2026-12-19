test_that("html_read returns a parsed document without executed code", {
    html <- tempfile(fileext = ".html")

    writeLines(
        c(
            "<html><body><main>",
            "<p>Text.</p>",
            "<div class=\"sourceCode cell-code\"><pre><code>x <- 1</code></pre></div>",
            "<div class=\"cell-output\">Output</div>",
            "</main></body></html>"
        ),
        html
    )

    doc <- html_read(html)

    expect_s3_class(doc, "xml_document")
    expect_length(xml2::xml_find_all(doc, "//div[contains(@class, 'cell-code')]"), 0)
    expect_length(xml2::xml_find_all(doc, "//div[@class = 'cell-output']"), 1)
})

test_that("html_read keeps static code blocks in the text", {
    html <- tempfile(fileext = ".html")

    writeLines(
        c(
            "<html><body><main>",
            "<div class=\"sourceCode\"><pre><code>library(quartowp)</code></pre></div>",
            "</main></body></html>"
        ),
        html
    )

    doc <- html_read(html)

    expect_length(xml2::xml_find_all(doc, "//div[@class = 'sourceCode']"), 1)
})

test_that("html_read keeps executed code if code is TRUE", {
    html <- tempfile(fileext = ".html")

    writeLines(
        c(
            "<html><body><main>",
            "<div class=\"sourceCode cell-code\"><pre><code>x <- 1</code></pre></div>",
            "<div class=\"cell-output\">Output</div>",
            "</main></body></html>"
        ),
        html
    )

    doc <- html_read(html, code = TRUE)

    expect_length(xml2::xml_find_all(doc, "//div[contains(@class, 'cell-code')]"), 1)
    expect_length(xml2::xml_find_all(doc, "//div[@class = 'cell-output']"), 1)
})

test_that("html_read removes copy buttons but keeps the code if code is TRUE", {
    html <- tempfile(fileext = ".html")

    writeLines(
        c(
            "<html><body><main>",
            '<div class="sourceCode cell-code"><pre><code>x <- 1</code></pre></div>',
            '<button class="code-copy-button"><i class="bi"></i></button>',
            "</main></body></html>"
        ),
        html
    )

    doc <- html_read(html, code = TRUE)

    expect_length(xml2::xml_find_all(doc, "//button"), 0)
    expect_length(xml2::xml_find_all(doc, "//div[contains(@class, 'cell-code')]"), 1)
})
