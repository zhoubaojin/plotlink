test_that("a plotlink object is a gtable with one grob per link", {
  p1 <- ggplot2::ggplot(mtcars, aes(wt, factor(cyl))) +
    ggplot2::geom_point()
  p2 <- ggplot2::ggplot(mtcars, aes(hp, factor(cyl))) +
    ggplot2::geom_point()

  links <- link_table(from = c("4", "6", "8"), to = c("4", "6", "8"))
  p <- link_y(p1, p2, links = links)

  expect_s3_class(p, "plotlink")
  expect_s3_class(p, "gtable")
  expect_equal(nrow(attr(p, "links")), 3)
  expect_true("plotlink-links" %in% p$layout$name)

  spec <- attr(p, "spec")
  expect_equal(length(spec$frac1), 3)
  expect_equal(spec$mode, "y")
})

test_that("the default relation links identical labels", {
  p1 <- ggplot2::ggplot(mtcars, aes(wt, factor(cyl))) + ggplot2::geom_point()
  p2 <- ggplot2::ggplot(mtcars, aes(hp, factor(cyl))) + ggplot2::geom_point()

  p <- link_y(p1, p2)
  expect_equal(attr(p, "links")$from, c("4", "6", "8"))
  expect_equal(attr(p, "links")$to, c("4", "6", "8"))
})

test_that("continuous axes are rejected", {
  p1 <- ggplot2::ggplot(mtcars, aes(wt, mpg)) + ggplot2::geom_point()
  p2 <- ggplot2::ggplot(mtcars, aes(hp, disp)) + ggplot2::geom_point()

  expect_error(link_y(p1, p2), "categorical")
  expect_error(link_x(p1, p2), "categorical")
})

test_that("unknown nodes are reported", {
  p1 <- ggplot2::ggplot(mtcars, aes(wt, factor(cyl))) + ggplot2::geom_point()
  p2 <- ggplot2::ggplot(mtcars, aes(hp, factor(cyl))) + ggplot2::geom_point()

  expect_error(
    link_y(p1, p2, links = link_table("99", "4")),
    "Unknown `from` node"
  )
  expect_error(
    link_y(p1, p2, links = link_table("4", "99")),
    "Unknown `to` node"
  )
})

test_that("the relation table needs from and to", {
  p1 <- ggplot2::ggplot(mtcars, aes(wt, factor(cyl))) + ggplot2::geom_point()
  p2 <- ggplot2::ggplot(mtcars, aes(hp, factor(cyl))) + ggplot2::geom_point()

  expect_error(
    link_y(p1, p2, links = data.frame(a = "4", b = "4")),
    "must contain a `from`"
  )
})

test_that("graphical properties can be mapped to a column", {
  p1 <- ggplot2::ggplot(mtcars, aes(wt, factor(cyl))) + ggplot2::geom_point()
  p2 <- ggplot2::ggplot(mtcars, aes(hp, factor(cyl))) + ggplot2::geom_point()

  links <- link_table(
    from = c("4", "6", "8"), to = c("4", "6", "8"),
    score = c(1, 2, 3), grp = c("a", "b", "a")
  )

  p <- link_y(p1, p2, links = links, linewidth = score, alpha = 0.4,
              colour = grp)
  spec <- attr(p, "spec")

  expect_equal(spec$gp$alpha, rep(0.4, 3))
  expect_equal(spec$gp$lwd, c(1, 2, 3) * plotlink:::.pt)
  expect_equal(spec$gp$col[1], spec$gp$col[3])
  expect_false(spec$gp$col[1] == spec$gp$col[2])
})

test_that("properties accept an expression of the columns of links", {
  p1 <- ggplot2::ggplot(mtcars, aes(wt, factor(cyl))) + ggplot2::geom_point()
  p2 <- ggplot2::ggplot(mtcars, aes(hp, factor(cyl))) + ggplot2::geom_point()

  links <- link_table(
    from = c("4", "6", "8"), to = c("4", "6", "8"),
    score = c(1, 2, 3), weight = c(0.5, 0.5, 0.5)
  )

  p <- link_y(p1, p2, links = links, linewidth = score * weight,
              alpha = 0.5 + score / 10, arrow_size = score + 1)
  spec <- attr(p, "spec")

  expect_equal(spec$gp$lwd, c(0.5, 1, 1.5) * plotlink:::.pt)
  expect_equal(spec$gp$alpha, c(0.6, 0.7, 0.8))
  expect_equal(spec$arrow$size, c(2, 3, 4))
})

test_that("constants are recycled over the links", {
  p1 <- ggplot2::ggplot(mtcars, aes(wt, factor(cyl))) + ggplot2::geom_point()
  p2 <- ggplot2::ggplot(mtcars, aes(hp, factor(cyl))) + ggplot2::geom_point()

  p <- link_y(p1, p2, colour = "steelblue", arrow_size = 4)
  spec <- attr(p, "spec")

  expect_equal(spec$gp$col, rep("steelblue", 3))
  expect_equal(spec$arrow$size, rep(4, 3))
})

test_that("a colour scale translates categorical groups", {
  p1 <- ggplot2::ggplot(mtcars, aes(wt, factor(cyl))) + ggplot2::geom_point()
  p2 <- ggplot2::ggplot(mtcars, aes(hp, factor(cyl))) + ggplot2::geom_point()

  links <- link_table(
    from = c("4", "6", "8"), to = c("4", "6", "8"),
    grp = c("up", "down", "up")
  )
  p <- link_y(p1, p2, links = links, colour = grp,
              colour_scale = c(up = "#F8766D", down = "#00BFC4"))
  spec <- attr(p, "spec")

  expect_equal(spec$gp$col, c("#F8766D", "#00BFC4", "#F8766D"))
})

test_that("the x mode moves the axis of the second plot and keeps labels", {
  p1 <- ggplot2::ggplot(mtcars, aes(factor(cyl), mpg)) +
    ggplot2::geom_col() + ggplot2::theme(axis.title.x = element_blank())
  p2 <- ggplot2::ggplot(mtcars, aes(factor(cyl), hp)) +
    ggplot2::geom_col() + ggplot2::theme(axis.title.x = element_blank())

  p <- link_x(p1, p2)
  spec <- attr(p, "spec")

  expect_equal(spec$mode, "x")
  # the labels of p2 must sit above its panel
  gt <- p
  axis_row <- gt$layout$t[gt$layout$name == "axis-t-2"]
  panel_row <- gt$layout$t[gt$layout$name == "panel-2"]
  expect_lt(axis_row, panel_row)
})

test_that("the corridor adds one column or one row", {
  y <- test_plots_y()
  x <- test_plots_x()

  raw_y <- patchwork::patchworkGrob(patchwork::wrap_plots(y$p1, y$p2, ncol = 2))
  raw_x <- patchwork::patchworkGrob(patchwork::wrap_plots(x$p1, x$p2, ncol = 1))

  py <- link_y(y$p1, y$p2)
  px <- link_x(x$p1, x$p2)

  # both test plots carry a y axis title, which is moved to the outer edge: one
  # column for the corridor and one for each title
  expect_equal(ncol(py), ncol(raw_y) + 3L)
  expect_equal(nrow(px), nrow(raw_x) + 1L)
})

test_that("the y axis titles are moved to the outer edge", {
  y <- test_plots_y()
  p <- link_y(y$p1, y$p2)

  left <- p$layout$l[p$layout$name == "plotlink-title-left"]
  right <- p$layout$r[p$layout$name == "plotlink-title-right"]
  expect_equal(left, 1L)
  expect_equal(right, ncol(p))
})

test_that("plotlink objects can be saved", {
  p1 <- ggplot2::ggplot(mtcars, aes(wt, factor(cyl))) + ggplot2::geom_point()
  p2 <- ggplot2::ggplot(mtcars, aes(hp, factor(cyl))) + ggplot2::geom_point()
  p <- link_y(p1, p2)

  file <- tempfile(fileext = ".png")
  on.exit(unlink(file), add = TRUE)
  save_plotlink(p, file, width = 6, height = 3, dpi = 50)
  expect_true(file.exists(file))
  expect_gt(file.size(file), 0)
})
