# Build a small rendered-Quarto-like document with the given <img> tags
make_html <- function(images, header = "") {
    xml2::read_html(paste0(
        "<html><body><main>",
        "<header>", header, "</header>",
        "<div><p>Text</p>", paste(images, collapse = "\n"), "</div>",
        "</main></body></html>"
    ))
}

# Create an (empty) file below dir, including subfolders
make_file <- function(dir, name) {
    path <- file.path(dir, name)
    dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
    file.create(path)
    path
}

test_that("html_image_paths resolves relative paths against the folder", {
    dir <- withr::local_tempdir()
    png <- make_file(dir, "post_files/figure-html/plot-1.png")
    html <- make_html('<img src="post_files/figure-html/plot-1.png">')

    paths <- html_image_paths(html, dir)

    expect_equal(
        unname(paths),
        normalizePath(png)
    )
    expect_equal(names(paths), "post_files/figure-html/plot-1.png")
})

test_that("html_image_paths lists each file once", {
    dir <- withr::local_tempdir()
    make_file(dir, "plot.png")
    html <- make_html(rep('<img src="plot.png">', 2))

    expect_length(html_image_paths(html, dir), 1)
})

test_that("html_image_paths leaves external images alone", {
    dir <- withr::local_tempdir()
    html <- make_html(c(
        '<img src="https://example.com/a.png">',
        '<img src="http://example.com/b.png">',
        '<img src="//example.com/c.png">'
    ))

    expect_length(html_image_paths(html, dir), 0)
})

test_that("html_image_paths decodes percent-encoded file names", {
    dir <- withr::local_tempdir()
    make_file(dir, "my plot.png")
    html <- make_html('<img src="my%20plot.png">')

    paths <- html_image_paths(html, dir)

    expect_equal(names(paths), "my%20plot.png")
    expect_true(file.exists(paths[[1]]))
})

test_that("html_image_paths ignores images in the title block", {
    dir <- withr::local_tempdir()
    html <- make_html(character(), header = '<img src="banner.png">')

    expect_length(html_image_paths(html, dir), 0)
})

test_that("html_image_paths rejects embedded images", {
    dir <- withr::local_tempdir()
    html <- make_html('<img src="data:image/png;base64,AAAA">')

    expect_error(html_image_paths(html, dir), "embed-resources")
})

test_that("html_image_paths names all missing files", {
    dir <- withr::local_tempdir()
    make_file(dir, "there.png")
    html <- make_html(c(
        '<img src="there.png">',
        '<img src="gone-1.png">',
        '<img src="gone-2.png">'
    ))

    expect_error(html_image_paths(html, dir), "gone-1.png, gone-2.png")
})

test_that("html_image_paths rejects unsupported image types", {
    dir <- withr::local_tempdir()
    make_file(dir, "plot.svg")
    html <- make_html('<img src="plot.svg">')

    expect_error(html_image_paths(html, dir), "Unsupported image type")
})

test_that("html_replace_images replaces only the uploaded images", {
    html <- make_html(c(
        '<img src="plot.png">',
        '<img src="https://example.com/a.png">'
    ))
    urls <- c("plot.png" = "https://wp.example/uploads/plot.png")

    result <- html_replace_images(html, urls)

    src <- xml2::xml_attr(html_content_images(html), "src")
    expect_equal(
        src,
        c("https://wp.example/uploads/plot.png", "https://example.com/a.png")
    )
    # The document is changed in place and also returned
    expect_identical(result, html)
})

test_that("html_replace_images handles several images and no images", {
    html <- make_html(c('<img src="a.png">', '<img src="b.png">'))
    urls <- c("a.png" = "https://wp.example/a.png",
              "b.png" = "https://wp.example/b.png")

    html_replace_images(html, urls)

    expect_equal(
        xml2::xml_attr(html_content_images(html), "src"),
        c("https://wp.example/a.png", "https://wp.example/b.png")
    )

    no_images <- make_html(character())
    expect_no_error(html_replace_images(no_images, urls))
    expect_no_error(html_replace_images(html, character()))
})
