library(plotlink)

test_that("plots_link returns a patchwork object", {
  skip_if_not_installed("patchwork")
  set.seed(1)
  cats <- paste0("gene", 1:4)
  d1 <- data.frame(gene = factor(cats, levels = cats), x = rnorm(4))
  d2 <- data.frame(gene = factor(cats, levels = cats), x = rnorm(4))
  p1 <- ggplot2::ggplot(d1, ggplot2::aes(x, gene)) + ggplot2::geom_point()
  p2 <- ggplot2::ggplot(d2, ggplot2::aes(x, gene)) + ggplot2::geom_point()
  links <- data.frame(g1 = cats, g2 = rev(cats))

  out <- plots_link(p1, p2, links, link_left = "g1", link_right = "g2")
  expect_s3_class(out, "patchwork")
})

test_that("plots_link supports curve and colour grouping", {
  skip_if_not_installed("patchwork")
  set.seed(1)
  cats <- paste0("gene", 1:4)
  d1 <- data.frame(gene = factor(cats, levels = cats), x = rnorm(4))
  d2 <- data.frame(gene = factor(cats, levels = cats), x = rnorm(4))
  p1 <- ggplot2::ggplot(d1, ggplot2::aes(x, gene)) + ggplot2::geom_point()
  p2 <- ggplot2::ggplot(d2, ggplot2::aes(x, gene)) + ggplot2::geom_point()
  links <- data.frame(g1 = cats, g2 = rev(cats),
                      grp = c("a", "a", "b", "b"))

  out <- plots_link(p1, p2, links, link_left = "g1", link_right = "g2",
                      link_type = "curve", link_color_by = "grp")
  expect_s3_class(out, "patchwork")
})

test_that("plots_link handles differing category sets", {
  skip_if_not_installed("patchwork")
  set.seed(1)
  d1 <- data.frame(gene = factor(paste0("gene", 1:3)), x = rnorm(3))
  d2 <- data.frame(gene = factor(paste0("gene", 2:4)), x = rnorm(3))
  p1 <- ggplot2::ggplot(d1, ggplot2::aes(x, gene)) + ggplot2::geom_point()
  p2 <- ggplot2::ggplot(d2, ggplot2::aes(x, gene)) + ggplot2::geom_point()
  links <- data.frame(g1 = c("gene1", "gene2"), g2 = c("gene3", "gene4"))

  out <- plots_link(p1, p2, links, link_left = "g1", link_right = "g2")
  expect_s3_class(out, "patchwork")
})

test_that("plots_link supports faceted plots via facet_by", {
  skip_if_not_installed("patchwork")
  set.seed(1)
  d1 <- data.frame(gene = rep(paste0("gene", 1:4), times = 2),
                   x = rnorm(8), grp = rep(c("A", "B"), each = 4))
  d2 <- data.frame(gene = rep(paste0("gene", 1:4), times = 2),
                   x = rnorm(8), grp = rep(c("A", "B"), each = 4))
  p1 <- ggplot2::ggplot(d1, ggplot2::aes(x, gene)) + ggplot2::geom_point() +
    ggplot2::facet_grid(rows = ggplot2::vars(grp))
  p2 <- ggplot2::ggplot(d2, ggplot2::aes(x, gene)) + ggplot2::geom_point() +
    ggplot2::facet_grid(rows = ggplot2::vars(grp))
  links <- data.frame(g1 = rep(paste0("gene", 1:4), 2),
                      g2 = rep(paste0("gene", 1:4), 2),
                      grp = rep(c("A", "B"), each = 4))

  out <- plots_link(p1, p2, links, link_left = "g1", link_right = "g2",
                    facet_by = "grp")
  expect_s3_class(out, "patchwork")
})

test_that("plots_link errors without facet_by for faceted plots", {
  skip_if_not_installed("patchwork")
  set.seed(1)
  d1 <- data.frame(gene = rep(paste0("gene", 1:4), times = 2),
                   x = rnorm(8), grp = rep(c("A", "B"), each = 4))
  p1 <- ggplot2::ggplot(d1, ggplot2::aes(x, gene)) + ggplot2::geom_point() +
    ggplot2::facet_grid(rows = ggplot2::vars(grp))
  p2 <- p1
  links <- data.frame(g1 = paste0("gene", 1:4), g2 = paste0("gene", 1:4))

  expect_error(
    plots_link(p1, p2, links, link_left = "g1", link_right = "g2"),
    "facet_by"
  )
})
