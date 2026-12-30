# The grob that draws the links, plus the gtable surgery used to make room
# for it between the two panels.

# Resolve a vector of grid units into inches.
#
# `convertWidth()` / `convertHeight()` cannot resolve "null" units outside a
# layout, so they are distributed over the space that is left once the fixed
# part of the vector has been subtracted -- which is exactly what grid does
# when it builds the layout of a gtable.
resolve_units <- function(u, total, dim = c("width", "height")) {
  dim <- match.arg(dim)
  types <- grid::unitType(u)
  values <- as.numeric(u)
  out <- numeric(length(u))
  flexible <- types == "null"

  if (any(!flexible)) {
    out[!flexible] <- if (dim == "width") {
      grid::convertWidth(u[!flexible], "in", valueOnly = TRUE)
    } else {
      grid::convertHeight(u[!flexible], "in", valueOnly = TRUE)
    }
  }
  if (any(flexible)) {
    free <- max(total - sum(out[!flexible]), 0)
    out[flexible] <- free * values[flexible] / sum(values[flexible])
  }
  out
}

# A gTree that resolves the link geometry when it is drawn, i.e. at a moment
# when the "null" widths and heights of the surrounding gtable are known and
# the device aspect ratio is fixed. Positions are therefore always exact,
# whatever the output size is.
link_grob <- function(spec) {
  grid::gTree(spec = spec, name = "plotlink-links", cl = "plotlink_link")
}

#' @export
#' @method makeContent plotlink_link
makeContent.plotlink_link <- function(x) {
  spec <- x$spec

  # The grob spans the whole gtable, so its viewport *is* the figure.
  total_w <- grid::convertWidth(grid::unit(1, "npc"), "in", valueOnly = TRUE)
  total_h <- grid::convertHeight(grid::unit(1, "npc"), "in", valueOnly = TRUE)
  w_in <- resolve_units(spec$widths, total_w, "width")
  h_in <- resolve_units(spec$heights, total_h, "height")

  # Left edge of column `k` (1 = left edge of the gtable).
  left_of <- function(k) {
    if (k <= 1L) 0 else sum(w_in[seq_len(k - 1L)]) / total_w
  }
  # Bottom edge of row `k` (1 = top row).
  bottom_of <- function(k) {
    1 - sum(h_in[seq_len(k)]) / total_h
  }
  top_of <- function(k) {
    if (k <= 1L) 1 else 1 - sum(h_in[seq_len(k - 1L)]) / total_h
  }
  # Width of column `k`, as a fraction of the full figure width.
  width_of <- function(k) w_in[k] / total_w
  right_of <- function(k) left_of(k) + width_of(k)

  pad_w <- grid::convertWidth(spec$padding, "in", valueOnly = TRUE) / total_w
  pad_h <- grid::convertHeight(spec$padding, "in", valueOnly = TRUE) / total_h

  # Position of a category inside a panel, as a fraction of the panel extent.
  along_y <- function(cells, frac) {
    yb <- bottom_of(cells["b"])
    yt <- top_of(cells["t"])
    yb + frac * (yt - yb)
  }
  along_x <- function(cells, frac) {
    xl <- left_of(cells["l"])
    xr <- right_of(cells["r"])
    xl + frac * (xr - xl)
  }

  p1 <- spec$panel1
  p2 <- spec$panel2
  n <- length(spec$frac1)

  # --- the two ends of the corridor ----------------------------------------
  if (isTRUE(spec$faceted)) {
    geo <- facet_geometry(spec, total_w, total_h)
    if (spec$mode == "y") {
      x_start <- geo$x_start + pad_w
      x_end <- geo$x_end - pad_w
      y_p1 <- geo$p1
      y_p2 <- geo$p2
    } else {
      y_start <- geo$y_start - pad_h
      y_end <- geo$y_end + pad_h
      x_p1 <- geo$p1
      x_p2 <- geo$p2
    }
    corridor_in <- geo$corridor_in
  } else if (spec$mode == "y") {
    x_start <- left_of(spec$label1 + 1L) + pad_w
    x_end <- left_of(spec$label2) - pad_w
    y_p1 <- along_y(p1, spec$frac1)
    y_p2 <- along_y(p2, spec$frac2)
    corridor_in <- (left_of(spec$label2) - left_of(spec$label1 + 1L)) * total_w
  } else {
    y_start <- bottom_of(spec$label1) - pad_h
    y_end <- top_of(spec$label2) + pad_h
    x_p1 <- along_x(p1, spec$frac1)
    x_p2 <- along_x(p2, spec$frac2)
    corridor_in <- (bottom_of(spec$label1) - top_of(spec$label2)) * total_h
  }

  # Radius of a self link, kept small enough to stay inside the corridor.
  loop_r <- grid::convertWidth(spec$loop_size, "in", valueOnly = TRUE)
  loop_r <- min(loop_r, 0.45 * max(corridor_in, 0))

  # Arrow head of link `i`, possibly at both ends or at neither.
  arrow_of <- function(i) {
    first <- spec$arrow$first[i]
    last <- spec$arrow$last[i]
    ends <- if (first && last) {
      "both"
    } else if (first) {
      "first"
    } else if (last) {
      "last"
    } else {
      NULL
    }
    if (is.null(ends)) {
      return(NULL)
    }
    grid::arrow(
      angle = spec$arrow$angle,
      length = grid::unit(spec$arrow$size[i], "mm"),
      ends = ends,
      type = spec$arrow$type
    )
  }

  kids <- vector("list", n)
  for (i in seq_len(n)) {
    arw <- arrow_of(i)
    # A closed head is a triangle filled with the colour of the link, the way
    # the arrows of a CellChat network figure are drawn.
    fill <- if (identical(spec$arrow$type, "closed")) spec$gp$col[i] else NA
    gp <- grid::gpar(
      col = spec$gp$col[i],
      fill = fill,
      lwd = spec$gp$lwd[i],
      lty = spec$gp$lty[i],
      alpha = spec$gp$alpha[i],
      lineend = "round",
      linejoin = "round"
    )

    if (isTRUE(spec$loop[i])) {
      # A self link: the line leaves the node, circles once and comes back with
      # a short tail on which the arrow head sits. 300 degrees of circle leave
      # an opening at the node side, so the returning stroke does not lie on
      # top of the outgoing one.
      side <- spec$loop_side[i]
      # The loop grows into the corridor: rightwards from `p1` and leftwards
      # from `p2` in the side-by-side layout, downwards and upwards in the
      # stacked one.
      dir <- if (side == 1L) 1 else -1
      if (spec$mode == "x") dir <- -dir
      theta <- seq(pi, -120 * pi / 180, length.out = 100)
      if (spec$mode == "y") {
        node_x <- if (side == 1L) x_start else x_end
        node_y <- if (side == 1L) y_p1[i] else y_p2[i]
        kid <- grid::linesGrob(
          x = c(
            node_x + dir * (loop_r / total_w) * (1 + cos(theta)),
            node_x
          ),
          y = c(
            node_y + (loop_r / total_h) * sin(theta),
            node_y - 0.35 * (loop_r / total_h)
          ),
          arrow = arw, gp = gp, name = paste0("link-", i)
        )
      } else {
        node_x <- if (side == 1L) x_p1[i] else x_p2[i]
        node_y <- if (side == 1L) y_start else y_end
        kid <- grid::linesGrob(
          x = c(
            node_x + (loop_r / total_w) * sin(theta),
            node_x - 0.35 * (loop_r / total_w)
          ),
          y = c(
            node_y + dir * (loop_r / total_h) * (1 + cos(theta)),
            node_y
          ),
          arrow = arw, gp = gp, name = paste0("link-", i)
        )
      }
    } else if (spec$mode == "y") {
      x0 <- x_start
      x1 <- x_end
      y0 <- y_p1[i]
      y1 <- y_p2[i]
      k <- spec$curvature[i]
      if (k > 0) {
        # A Sankey-like sigmoid: horizontal tangents at both nodes.
        kid <- grid::bezierGrob(
          x = c(x0, x0 + k * (x1 - x0), x1 - k * (x1 - x0), x1),
          y = c(y0, y0, y1, y1),
          arrow = arw, gp = gp, name = paste0("link-", i)
        )
      } else {
        kid <- grid::linesGrob(
          x = c(x0, x1), y = c(y0, y1),
          arrow = arw, gp = gp, name = paste0("link-", i)
        )
      }
    } else {
      x0 <- x_p1[i]
      x1 <- x_p2[i]
      y0 <- y_start
      y1 <- y_end
      k <- spec$curvature[i]
      if (k > 0) {
        kid <- grid::bezierGrob(
          x = c(x0, x0, x1, x1),
          y = c(y0, y0 + k * (y1 - y0), y1 - k * (y1 - y0), y1),
          arrow = arw, gp = gp, name = paste0("link-", i)
        )
      } else {
        kid <- grid::linesGrob(
          x = c(x0, x1), y = c(y0, y1),
          arrow = arw, gp = gp, name = paste0("link-", i)
        )
      }
    }

    kids[[i]] <- kid
  }

  grid::setChildren(x, do.call(grid::gList, kids))
}

# ---------------------------------------------------------------------------
# gtable helpers
# ---------------------------------------------------------------------------

# Column / row occupied by a named cell of a gtable, or NULL.
cell_pos <- function(gt, name, what = "l") {
  i <- which(gt$layout$name == name)
  if (!length(i)) {
    return(NULL)
  }
  gt$layout[[what]][i][1L]
}

# Insert extra space (the "corridor" that receives the links) after column `pos`
# or row `pos`, and return the updated gtable.
add_corridor <- function(gt, pos, gap, along = c("col", "row")) {
  along <- match.arg(along)
  if (is.numeric(gap)) {
    gap <- grid::unit(gap, "cm")
  }
  if (along == "col") {
    gtable::gtable_add_cols(gt, width = gap, pos = pos)
  } else {
    gtable::gtable_add_rows(gt, height = gap, pos = pos)
  }
}

# The four cell indices that delimit a panel.
panel_cells <- function(gt, plot) {
  name <- paste0("panel-", plot)
  cells <- c(
    t = cell_pos(gt, name, "t"),
    b = cell_pos(gt, name, "b"),
    l = cell_pos(gt, name, "l"),
    r = cell_pos(gt, name, "r")
  )
  if (length(cells) != 4L || anyNA(cells)) {
    stop(
      sprintf("Internal error: panel `%s` not found in the patchwork layout.", name),
      call. = FALSE
    )
  }
  cells
}
