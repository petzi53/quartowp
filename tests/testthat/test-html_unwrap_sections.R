# Helper: parse a body fragment inside <main>
parse_main <- function(...) {
    xml2::read_html(paste0("<html><body><main>", paste0(...), "</main></body></html>"))
}

main_html <- function(doc) {
    as.character(xml2::xml_find_first(doc, "//main"))
}

test_that("html_unwrap_sections replaces a section by its content", {
    doc <- parse_main(
        '<section id="intro" class="level2"><h2>Intro</h2><p>Text.</p></section>'
    )

    html_unwrap_sections(doc)

    expect_length(xml2::xml_find_all(doc, "//section"), 0)
    # Heading and paragraph are now direct children of <main>
    expect_equal(
        xml2::xml_name(xml2::xml_children(xml2::xml_find_first(doc, "//main"))),
        c("h2", "p")
    )
    expect_equal(xml2::xml_text(xml2::xml_find_first(doc, "//main/p")), "Text.")
})

test_that("html_unwrap_sections moves the section id to the heading", {
    doc <- parse_main(
        '<section id="intro" class="level2"><h2 class="anchored">Intro</h2><p>Text.</p></section>'
    )

    html_unwrap_sections(doc)

    expect_equal(xml2::xml_attr(xml2::xml_find_first(doc, "//h2"), "id"), "intro")
    # Other attributes of the heading stay
    expect_equal(xml2::xml_attr(xml2::xml_find_first(doc, "//h2"), "class"), "anchored")
})

test_that("html_unwrap_sections keeps an id the heading already has", {
    doc <- parse_main(
        '<section id="outer"><h2 id="own">Intro</h2></section>'
    )

    html_unwrap_sections(doc)

    expect_equal(xml2::xml_attr(xml2::xml_find_first(doc, "//h2"), "id"), "own")
})

test_that("html_unwrap_sections handles nested sections", {
    doc <- parse_main(
        '<section id="a" class="level2"><h2>A</h2><p>One.</p>',
        '<section id="b" class="level3"><h3>B</h3><p>Two.</p></section>',
        '<p>Three.</p></section>',
        '<section id="c" class="level2"><h2>C</h2></section>'
    )

    html_unwrap_sections(doc)

    expect_length(xml2::xml_find_all(doc, "//section"), 0)
    # Order of the content is unchanged
    expect_equal(
        xml2::xml_text(xml2::xml_children(xml2::xml_find_first(doc, "//main"))),
        c("A", "One.", "B", "Two.", "Three.", "C")
    )
    expect_equal(
        xml2::xml_attr(xml2::xml_find_all(doc, "//h2|//h3"), "id"),
        c("a", "b", "c")
    )
})

test_that("html_unwrap_sections drops the id of a section without heading", {
    doc <- parse_main(
        '<section id="footnotes" class="footnotes"><hr><ol><li id="fn1">Note</li></ol></section>'
    )

    html_unwrap_sections(doc)

    result <- main_html(doc)
    expect_false(grepl("<section", result, fixed = TRUE))
    expect_false(grepl('id="footnotes"', result, fixed = TRUE))
    # Targets of footnote links keep their id
    expect_match(result, '<li id="fn1">Note</li>', fixed = TRUE)
})

test_that("html_unwrap_sections leaves a document without sections alone", {
    doc <- parse_main("<p>Text.</p>")
    before <- main_html(doc)

    html_unwrap_sections(doc)

    expect_equal(main_html(doc), before)
})
