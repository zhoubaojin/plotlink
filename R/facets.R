# Support for faceted plots.
#
# A faceted plot is linked *facet by facet*: the first facet of `p1` is linked
# with the first facet of `p2`, the second with the second, and so on. The
# facets are counted along the linked axis (the panel rows for a y link, the
# panel columns for an x link); when one of the two plots has fewer facets the
# last one is reused. Inside a facet pair the links are the ones of the relation
# table, exactly as for single-panel plots.
#
# Geometry: a faceted plot is a gtable whose panels are stacked, so the two
# gtables cannot be merged into a single grid the way patchwork merges
# single-panel plots. They are placed side by side (or one above the other) as
# two blocks whose widths (heights) are concatenated, which keeps the two panels
# at the same size whatever the width of their axis labels.

# Panels to use for each facet pair, as panel numbers of the built plot.
facet_pair_panels <- function(info, axis) {
  lay <- info$layout
  key <- if (axis == "y") lay$ROW else lay$COL
  ord <- sort(unique(key))
  vapply(ord, function(k) as.integer(lay$PANEL[key == k][1L]), integer(1L))
}

# Position of `nodes` inside the panel of each facet pair: one row per node, one
# column per pair, `NA` when the label is not drawn in that panel.
pair_positions <- function(info, nodes, axis, n_pairs) {
  panels <- facet_pair_panels(info, axis)
  out <- matrix(NA_real_, length(nodes), n_pairs)
  for (k in seq_len(n_pairs)) {
    p <- info$panels[[panels[[min(k, length(panels))]]]]
    out[, k] <- p$npc[match(nodes, p$labels)]
  }
  out
}

# Panel cells of a faceted gtable, in the order of the panels of the built plot.
#
# ggplot2 names the facet cells `panel-<row>-<col>` for `facet_grid()` but
# `panel-<col>-<row>` for `facet_wrap()`, so the cells are sorted by position
# (top to bottom, left to right), which is the order of `PANEL` in the layout.
# A plot without facets keeps the single cell `panel`.
panel_cell_order <- function(grob) {
  i <- which(grepl("^panel$|^panel-[0-9]+(-[0-9]+)?$", grob$layout$name))
  if (!length(i)) {
    return(integer(0))
  }
  i[order(grob$layout$t[i], grob$layout$l[i])]
}

# The gtable row (y link) or column (x link) of the panel used by each pair.
pair_cells <- function(info, grob, axis, n_pairs) {
  panels <- facet_pair_panels(info, axis)
  cells <- panel_cell_order(grob)
  vapply(seq_len(n_pairs), function(k) {
    p <- panels[[min(k, length(panels))]]
    if (p > length(cells)) {
      stop(
        sprintf("Internal error: panel %d not found in the faceted layout.", p),
        call. = FALSE
      )
    }
    if (axis == "y") {
      as.integer(grob$layout$t[cells[p]])
    } else {
      as.integer(grob$layout$l[cells[p]])
    }
  }, integer(1L))
}

# Index of the axis cell column (y link) or row (x link) that carries the labels
# on the facing side of a plot.
facing_axis_index <- function(grob, side) {
  hit <- grepl(paste0("^axis-", side, "-[0-9]+"), grob$layout$name)
  if (!any(hit)) {
    return(NULL)
  }
  if (side %in% c("r", "l")) {
    idx <- grob$layout$l[hit]
    if (side == "r") max(idx) else min(idx)
  } else {
    idx <- grob$layout$t[hit]
    if (side == "b") max(idx) else min(idx)
  }
}

# Number of flexible ("null") widths (heights) of a gtable.
n_flexible <- function(u) {
  sum(grid::unitType(u) == "null")
}

# Add flexible spacer columns (rows) to a block, so that both blocks of a
# composition claim the same number of flexible units and their panels end up
# the same size. The spacers are added at the outer edge of the block, which
# keeps the corridor tight.
add_spacers <- function(g, n, side, axis) {
  if (n <= 0L) {
    return(g)
  }
  spacer <- grid::unit(rep(1, n), "null")
  if (axis == "y") {
    gtable::gtable_add_cols(g, spacer, pos = if (side == "left") 0L else ncol(g))
  } else {
    gtable::gtable_add_rows(g, spacer, pos = if (side == "top") 0L else nrow(g))
  }
}

# Compose two faceted plots as two blocks, with the corridor inserted in the
# first block right after its facing axis column (or row).
compose_facets <- function(g1, g2, axis, gap) {
  if (axis == "y") {
    flex1 <- n_flexible(g1$widths)
    flex2 <- n_flexible(g2$widths)
    g1 <- add_spacers(g1, flex2 - flex1, "left", axis)
    g2 <- add_spacers(g2, flex1 - flex2, "right", axis)
    pos <- facing_axis_index(g1, "r")
    if (is.null(pos)) {
      pos <- ncol(g1)
    }
    g1 <- gtable::gtable_add_cols(g1, gap, pos = pos)
  } else {
    flex1 <- n_flexible(g1$heights)
    flex2 <- n_flexible(g2$heights)
    g1 <- add_spacers(g1, flex2 - flex1, "top", axis)
    g2 <- add_spacers(g2, flex1 - flex2, "bottom", axis)
    pos <- facing_axis_index(g1, "b")
    if (is.null(pos)) {
      pos <- nrow(g1)
    }
    g1 <- gtable::gtable_add_rows(g1, gap, pos = pos)
  }
  recompose_facets(list(g1 = g1, g2 = g2), axis)
}

# Join the two blocks in one grid. The widths (heights) of the blocks are
# concatenated, so each block keeps its own columns (rows) and the two panels
# share the flexible space.
recompose_facets <- function(comp, axis) {
  g1 <- comp$g1
  g2 <- comp$g2
  if (axis == "y") {
    n1 <- length(g1$widths)
    gt <- gtable::gtable(
      widths = grid::unit.c(g1$widths, g2$widths),
      heights = grid::unit(1, "null")
    )
    gt <- gtable::gtable_add_grob(
      gt, g1, t = 1L, l = 1L, r = n1, z = 1,
      clip = "off", name = "plotlink-plot-1"
    )
    gt <- gtable::gtable_add_grob(
      gt, g2, t = 1L, l = n1 + 1L, r = n1 + length(g2$widths), z = 1,
      clip = "off", name = "plotlink-plot-2"
    )
  } else {
    n1 <- length(g1$heights)
    gt <- gtable::gtable(
      widths = grid::unit(1, "null"),
      heights = grid::unit.c(g1$heights, g2$heights)
    )
    gt <- gtable::gtable_add_grob(
      gt, g1, t = 1L, l = 1L, b = n1, z = 1,
      clip = "off", name = "plotlink-plot-1"
    )
    gt <- gtable::gtable_add_grob(
      gt, g2, t = n1 + 1L, l = 1L, b = n1 + length(g2$heights), z = 1,
      clip = "off", name = "plotlink-plot-2"
    )
  }
  list(gt = gt, g1 = g1, g2 = g2)
}

# Position of a category along the rows of a panel, as a fraction of the figure.
along_rows <- function(h, cell, frac, total) {
  before <- c(0, cumsum(h))[cell]
  bottom <- 1 - cumsum(h)[cell] / total
  top <- 1 - before / total
  bottom + frac * (top - bottom)
}

# Position of a category along the columns of a panel, as a fraction of the
# figure.
along_cols <- function(w, cell, frac, total) {
  before <- c(0, cumsum(w))[cell]
  (before + frac * w[cell]) / total
}

# Geometry of a faceted composition, as fractions of the figure.
#
# The two plots are two blocks of the outer grid, so each block keeps its own
# rows (columns) and its panels can be at different heights (widths); every
# panel pair is therefore positioned with the layout of its own block.
facet_geometry <- function(spec, total_w, total_h) {
  if (spec$mode == "y") {
    w_all <- resolve_units(spec$widths, total_w, "width")
    w1 <- w_all[seq_len(spec$nw1)]
    w2 <- w_all[-seq_len(spec$nw1)]
    h1 <- resolve_units(spec$h1, total_h, "height")
    h2 <- resolve_units(spec$h2, total_h, "height")

    x_start <- sum(w1[seq_len(spec$label1)]) / total_w
    x_end <- (sum(w1) +
      sum(w2[seq_len(max(spec$label2 - 1L, 0L))])) / total_w

    list(
      x_start = x_start, x_end = x_end,
      y_start = NA_real_, y_end = NA_real_,
      p1 = along_rows(h1, spec$cell1, spec$frac1, total_h),
      p2 = along_rows(h2, spec$cell2, spec$frac2, total_h),
      corridor_in = (x_end - x_start) * total_w
    )
  } else {
    h_all <- resolve_units(spec$heights, total_h, "height")
    h1 <- h_all[seq_len(spec$nh1)]
    h2 <- h_all[-seq_len(spec$nh1)]
    w1 <- resolve_units(spec$w1, total_w, "width")
    w2 <- resolve_units(spec$w2, total_w, "width")

    y_start <- 1 - sum(h1[seq_len(spec$label1)]) / total_h
    y_end <- 1 - (sum(h1) +
      sum(h2[seq_len(max(spec$label2 - 1L, 0L))])) / total_h

    list(
      x_start = NA_real_, x_end = NA_real_,
      y_start = y_start, y_end = y_end,
      p1 = along_cols(w1, spec$cell1, spec$frac1, total_w),
      p2 = along_cols(w2, spec$cell2, spec$frac2, total_w),
      corridor_in = (y_start - y_end) * total_h
    )
  }
}