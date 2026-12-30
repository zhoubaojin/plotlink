test_that("the side of each node is read from the label", {
  d <- test_plots_unique_y()
  links <- link_table(
    from = c("gene1", "protein b", "gene2"),
    to   = c("protein a", "gene2", "gene2")
  )
  p <- link_y_unique(d$p1, d$p2, links = links)
  spec <- attr(p, "spec")

  # the third link leaves gene2 and comes back to it
  expect_equal(spec$loop, c(FALSE, FALSE, TRUE))
  expect_equal(spec$loop_side, c(0L, 0L, 1L))

  # the arrow lands on the `to` node, whatever the direction of the link;
  # a self link gets the head on the stroke that returns to the node
  expect_equal(spec$arrow$last, c(TRUE, FALSE, TRUE))
  expect_equal(spec$arrow$first, c(FALSE, TRUE, FALSE))

  # one category per panel, taken from whichever node belongs to that panel
  expect_equal(length(spec$frac1), 3)
  expect_true(all(is.na(spec$frac2[3])))
})

test_that("a reversed link keeps its two ends in the right panel", {
  d <- test_plots_unique_y()

  forward <- attr(
    link_y_unique(d$p1, d$p2, links = link_table("gene2", "protein b")),
    "spec"
  )
  backward <- attr(
    link_y_unique(d$p1, d$p2, links = link_table("protein b", "gene2")),
    "spec"
  )

  # the same two nodes, so the same geometry ...
  expect_equal(forward$frac1, backward$frac1)
  expect_equal(forward$frac2, backward$frac2)
  # ... but the arrow follows the direction of the link
  expect_equal(forward$arrow$last, TRUE)
  expect_equal(forward$arrow$first, FALSE)
  expect_equal(backward$arrow$last, FALSE)
  expect_equal(backward$arrow$first, TRUE)
})

test_that("shared labels are refused by the unique variants", {
  d <- test_plots_y() # both plots use cyl 4/6/8
  expect_error(
    link_y_unique(d$p1, d$p2, links = link_table("4", "6")),
    "all different"
  )
})

test_that("a link inside one plot must be a self link", {
  d <- test_plots_unique_y()
  expect_error(
    link_y_unique(d$p1, d$p2, links = link_table("gene1", "gene3")),
    "stays inside one plot"
  )
  p <- link_y_unique(d$p1, d$p2, links = link_table("gene3", "gene3"))
  expect_true(attr(p, "spec")$loop)
})

test_that("the unique variants check their input", {
  d <- test_plots_unique_y()
  expect_error(link_y_unique(d$p1, d$p2), "`links` is required")
  expect_error(
    link_y_unique(d$p1, d$p2, links = link_table("nope", "protein a")),
    "Unknown `from` node"
  )
  expect_error(
    link_y_unique(d$p1, d$p2, links = link_table("gene1", "nope")),
    "Unknown `to` node"
  )
})

test_that("curvature is a share of the horizontal distance", {
  d <- test_plots_unique_y()
  links <- link_table("gene1", "protein a")

  p <- link_y_unique(d$p1, d$p2, links = links, curvature = 0.6)
  expect_equal(attr(p, "spec")$curvature, 0.6)

  expect_error(
    link_y_unique(d$p1, d$p2, links = links, curvature = 2),
    "between 0 and 1"
  )
})

test_that("link_x_unique links a stacked pair", {
  d <- test_plots_unique_x()
  p <- link_x_unique(d$p1, d$p2, links = link_table(c("mon", "tue"), c("am", "pm")))
  spec <- attr(p, "spec")

  expect_equal(spec$mode, "x")
  expect_equal(spec$arrow$last, c(TRUE, TRUE))
})

test_that("sigmoid and self links can be drawn", {
  d <- test_plots_unique_y()
  p <- link_y_unique(
    d$p1, d$p2,
    links = link_table(c("gene1", "gene2"), c("protein a", "gene2")),
    curvature = 0.5, arrow_ends = "both"
  )

  file <- tempfile(fileext = ".png")
  on.exit(unlink(file), add = TRUE)
  save_plotlink(p, file, width = 6, height = 3, dpi = 50)
  expect_true(file.exists(file))
  expect_gt(file.size(file), 0)
})
