test_that("a faceted y axis is linked once per facet pair", {
  p <- test_plots_facet_y()
  links <- link_table(from = c("g1", "g2"), to = c("p1", "p2"))

  link <- plotlink(p$p1, p$p2, links)

  expect_s3_class(link, "plotlink")
  spec <- attr(link, "spec")
  expect_true(isTRUE(spec$faceted))
  # two links in each of the two facet pairs
  expect_length(spec$frac1, 4L)
  expect_length(spec$frac2, 4L)
  # the two panels of a pair are at the same height, the two pairs apart
  expect_equal(spec$frac1[1:2], spec$frac2[1:2])
  expect_equal(spec$frac1[3:4], spec$frac2[3:4])
  expect_false(isTRUE(all.equal(spec$frac1[1], spec$frac1[3])))
  # no link is lost
  expect_false(anyNA(spec$frac1))
  expect_false(anyNA(spec$frac2))
})

test_that("a faceted x axis is linked once per facet pair", {
  p <- test_plots_facet_x()
  links <- link_table(from = c("g1", "g2"), to = c("p1", "p2"))

  link <- plotlink(p$p1, p$p2, links, axis = "x")

  spec <- attr(link, "spec")
  expect_length(spec$frac1, 4L)
  expect_equal(spec$frac1[1:2], spec$frac2[1:2])
  expect_equal(spec$frac1[3:4], spec$frac2[3:4])
  expect_false(isTRUE(all.equal(spec$frac1[1], spec$frac1[3])))
})

test_that("facet_grid() is linked like facet_wrap()", {
  p <- test_plots_facet_y()
  p$p1 <- p$p1 + ggplot2::facet_grid(grp ~ .)
  p$p2 <- p$p2 + ggplot2::facet_grid(grp ~ .)
  links <- link_table(from = "g2", to = "p3")

  spec <- attr(plotlink(p$p1, p$p2, links), "spec")
  expect_length(spec$frac1, 2L)
  expect_equal(spec$frac1[1] < 0.5, spec$frac1[2] > 0.5)
})

test_that("one faceted plot is paired with a single-panel plot", {
  p <- test_plots_facet_y()
  plain <- ggplot2::ggplot(
    data.frame(prot = c("p1", "p2"), value = c(1, 2)),
    ggplot2::aes(value, prot)
  ) +
    ggplot2::geom_point() +
    ggplot2::theme(axis.title.y = ggplot2::element_blank())

  spec <- attr(plotlink(p$p1, plain, link_table(from = "g1", to = "p2")), "spec")
  expect_length(spec$frac1, 2L)
  # the single panel is reused, so both ends of a pair share the same height
  expect_equal(spec$frac2[1], spec$frac2[2])
})

test_that("free scales drop the links a facet does not draw", {
  a <- data.frame(
    gene = factor(rep(c("g1", "g2"), 2)), grp = rep(c("A", "B"), each = 2),
    value = c(1, 2, 3, 4)
  )
  b <- data.frame(
    prot = factor(c("p1", "p2", "q1", "q2")),
    grp = c("A", "A", "B", "B"),
    value = c(1, 2, 3, 4)
  )
  p1 <- ggplot2::ggplot(a, ggplot2::aes(value, gene)) +
    ggplot2::geom_point() +
    ggplot2::facet_wrap(~grp, ncol = 1) +
    ggplot2::theme(axis.title.y = ggplot2::element_blank())
  p2 <- ggplot2::ggplot(b, ggplot2::aes(value, prot)) +
    ggplot2::geom_point() +
    ggplot2::facet_wrap(~grp, ncol = 1, scales = "free_y") +
    ggplot2::theme(axis.title.y = ggplot2::element_blank())
  links <- link_table(from = c("g1", "g2"), to = c("p1", "q1"))

  expect_message(
    link <- plotlink(p1, p2, links),
    "facet-specific links were dropped"
  )
  spec <- attr(link, "spec")
  # g1 -> p1 in facet A and g2 -> q1 in facet B; the rest is not drawable
  expect_length(spec$frac1, 2L)
})

test_that("the links of a faceted plot use categorical axes only", {
  p <- test_plots_facet_y()
  p$p2 <- p$p2 + ggplot2::coord_flip()

  expect_error(
    plotlink(p$p1, p$p2, link_table(from = "g1", to = "p1")),
    "categorical axes only"
  )
})

test_that("a faceted plot keeps the panel size of both blocks", {
  p <- test_plots_facet_y()
  p$p1 <- p$p1 + ggplot2::facet_grid(grp ~ ., switch = "y")
  links <- link_table(from = "g1", to = "p1")

  gt <- plotlink(p$p1, p$p2, links)
  spec <- attr(gt, "spec")
  w <- plotlink:::facet_geometry(spec, 10, 6)
  # the same fraction of a panel is used on both sides, so the two label
  # columns of a pair are at the same height
  expect_equal(spec$frac1, spec$frac2)
  expect_true(all(w$p1 >= 0 & w$p1 <= 1))
  expect_true(all(w$p2 >= 0 & w$p2 <= 1))
})

test_that("the unique links work inside facets", {
  p <- test_plots_facet_y()
  links <- link_table(from = c("g1", "p2"), to = c("p1", "g2"))

  spec <- attr(link_y_unique(p$p1, p$p2, links, arrow_ends = "both"), "spec")
  expect_length(spec$frac1, 4L)
  expect_true(all(spec$arrow$first))
  expect_true(all(spec$arrow$last))
})
