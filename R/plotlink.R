#' Link the categorical axes of two ggplot2 plots
#'
#' `plotlink()` composes two [ggplot2][ggplot2::ggplot] plots with
#' [patchwork][patchwork::patchwork] and draws link lines, optionally with
#' arrow heads, between the **categorical** labels of the axis shared by the
#' two plots:
#'
#' * `axis = "y"` places the plots side by side (`p1 + p2`) and links their
#'   y axes. The y labels of `p1` are moved to the right and those of `p2` to
#'   the left, so that both label columns face each other across the central
#'   corridor in which the links are drawn.
#' * `axis = "x"` stacks the plots (`p1 / p2`) and links their x axes. The
#'   x labels of `p2` are moved to the top so that they face the x labels at
#'   the bottom of `p1`.
#'
#' Only categorical axes can be linked: a numeric (continuous) axis is rejected
#' with an informative error, because a link between two continuous scales has
#' no meaning. Arrow heads, colour, line width, line type, transparency and
#' curvature can each be a constant *or* be mapped to a column of `links`,
#' exactly like the aesthetics of [ggplot2::geom_line()].
#'
#' In `plotlink()` every `from` value belongs to `p1` and every `to` value to
#' `p2`. When the two axes share no label and a link may run in either
#' direction (or may leave a node and come back to it), use
#' [link_y_unique()] / [link_x_unique()] instead.
#'
#' Faceted plots are linked facet by facet: the first facet of `p1` with the
#' first facet of `p2`, the second with the second, and so on; a label that the
#' current facet does not draw (with free scales, for instance) is skipped. The
#' facets are counted along the linked axis, i.e. the panel rows for
#' `axis = "y"` and the panel columns for `axis = "x"`; when one plot has fewer
#' facets than the other, its last facet is reused. A faceted plot is a stacked
#' grid of panels, so a faceted composition is assembled as two blocks instead
#' of a single patchwork grid, with the two blocks kept at the same panel size.
#'
#' @param p1,p2 [ggplot2][ggplot2::ggplot] objects; each may be faceted with
#'   [ggplot2::facet_grid()] or [ggplot2::facet_wrap()].
#' @param links A data frame describing the relation between the two axes, with
#'   the columns `from` (a label of the linked axis of `p1`) and `to` (a label
#'   of the linked axis of `p2`), usually built with [link_table()]. Any other
#'   column can be mapped by the arguments below. When `NULL`, nodes with
#'   identical labels are linked.
#' @param axis `"y"` to link the y axes of two plots placed side by side
#'   (`p1 + p2`), `"x"` to link the x axes of two stacked plots (`p1 / p2`).
#' @param colour,linewidth,linetype,alpha Graphical properties of the links.
#'   Supply a constant (`colour = "steelblue"`, `linewidth = 0.8`, `alpha = 0.6`),
#'   the bare name of a column of `links` (`colour = regulation`,
#'   `linewidth = weight`), or an expression of those columns
#'   (`linewidth = weight * 0.9`), which is evaluated like an aesthetic of
#'   `ggplot2`. When left unspecified, a column of `links` with the same name is
#'   used if it exists, otherwise the default (`"grey30"`, `0.6`, `"solid"`, `1`).
#'   `linewidth` follows ggplot2 semantics (millimetres).
#' @param colour_scale Optional named vector of colours (or a function) used
#'   when `colour` is mapped to a categorical column, e.g.
#'   `c(up = "#F8766D", down = "#00BFC4")`. Without it the categories are
#'   coloured with the default discrete palette of ggplot2.
#' @param arrow_size Length of the arrow head in millimetres; a number or a
#'   column of `links`. Default `2.5`.
#' @param arrow_ends Where to draw the arrow head, relative to the direction of
#'   the link (from `from` to `to`): `"to"` (at the `to` node, the default),
#'   `"from"`, `"both"` or `"none"`. A self link leaves and returns to its node
#'   and gets a head on the returning stroke.
#' @param arrow_type `"closed"` (default) draws the usual filled triangle head,
#'   like the arrows of a CellChat network figure; `"open"` draws a two-stroke
#'   head instead.
#' @param arrow_angle Angle of the arrow head in degrees. Default `30`.
#' @param curvature Strength of the Sankey-like sigmoid used to draw a link:
#'   `0` (default) draws a straight line, `0.5` gives the classic smooth
#'   S-curve that leaves both nodes horizontally, `1` produces the most
#'   pronounced S. A number or a column of `links`.
#' @param gap Length of the corridor inserted between the two plots to receive
#'   the links, as a `grid::unit()` or a number of centimetres. Default
#'   `unit(1, "cm")`.
#' @param padding Space kept between the axis labels and the ends of the links,
#'   as a `grid::unit()`. Default `unit(1, "mm")`.
#' @param axis_position `"auto"` (default) moves the labels of the two plots so
#'   that they face each other (`p1` on the right and `p2` on the left for
#'   `axis = "y"`; the x labels of `p2` on top for `axis = "x"`). Use `"keep"`
#'   to leave the scales untouched; the links then start at the panel edge of
#'   whichever plot does not expose the labels on the facing side.
#' @param loop_size Radius of the small loop drawn for a self link (a link
#'   whose `from` and `to` are the same node), as a `grid::unit()` or a number
#'   of millimetres. See [link_y_unique()]. Default `unit(2.5, "mm")`.
#' @param warn Emit a warning when something in the corridor may hide the links
#'   (for example a legend placed on the facing side, or an axis title that the
#'   composition brings into the corridor). Default `TRUE`.
#'
#' @return A `plotlink` object, which is a [gtable][gtable::gtable] and can be
#'   drawn with `print()`, [grid::grid.draw()], [ggplot2::ggsave()] or
#'   [save_plotlink()].
#'
#' @seealso [link_y()], [link_x()], [link_y_unique()], [link_x_unique()],
#'   [link_table()], [save_plotlink()]
#'
#' @examples
#' library(ggplot2)
#'
#' genes <- data.frame(
#'   gene = paste0("gene", 1:6),
#'   enrichment = c(0.28, 0.65, 0.42, 0.92, 0.18, 0.35)
#' )
#' proteins <- data.frame(
#'   protein = c("protein ff", "protein e", "protein d",
#'               "protein c", "protein bbb", "protein a"),
#'   count = c(11, 12, 11, 12, 11, 10),
#'   regulation = c("up", "down", "up", "down", "up", "down")
#' )
#'
#' p1 <- ggplot(genes, aes(enrichment, factor(gene, levels = gene))) +
#'   geom_point(aes(size = enrichment), colour = "steelblue") +
#'   labs(x = "Enrichment", y = NULL)
#'
#' p2 <- ggplot(proteins, aes(count, factor(protein, levels = rev(protein)))) +
#'   geom_col(aes(fill = regulation)) +
#'   labs(x = "Count", y = NULL)
#'
#' links <- link_table(
#'   from = c("gene6", "gene5", "gene4", "gene3", "gene2", "gene1"),
#'   to   = c("protein ff", "protein e", "protein d",
#'            "protein c", "protein bbb", "protein a"),
#'   regulation = c("up", "down", "up", "down", "up", "down")
#' )
#'
#' p <- plotlink(p1, p2, links = links, colour = regulation, alpha = 0.7)
#' # print(p) draws the figure; save_plotlink() writes it to a file.
#' @export
plotlink <- function(p1, p2,
                     links = NULL,
                     axis = c("y", "x"),
                     colour = NULL,
                     colour_scale = NULL,
                     linewidth = NULL,
                     linetype = NULL,
                     alpha = NULL,
                     arrow_size = NULL,
                     curvature = NULL,
                     arrow_ends = c("to", "from", "both", "none"),
                     arrow_type = c("closed", "open"),
                     arrow_angle = 30,
                     gap = grid::unit(1, "cm"),
                     padding = grid::unit(1, "mm"),
                     axis_position = c("auto", "keep"),
                     loop_size = grid::unit(2.5, "mm"),
                     warn = TRUE) {
  axis <- match.arg(axis)
  arrow_ends <- match.arg(arrow_ends)
  arrow_type <- match.arg(arrow_type)
  axis_position <- match.arg(axis_position)

  info1 <- inspect_axis(p1, axis, "p1")
  info2 <- inspect_axis(p2, axis, "p2")
  links <- validate_links(links, info1$labels, info2$labels)
  n <- nrow(links)

  plotlink_build(
    info1 = info1, info2 = info2, links = links, axis = axis,
    side_from = rep(1L, n), side_to = rep(2L, n),
    loop = rep(FALSE, n), loop_side = integer(n),
    quo_colour = rlang::enquo(colour),
    quo_linewidth = rlang::enquo(linewidth),
    quo_linetype = rlang::enquo(linetype),
    quo_alpha = rlang::enquo(alpha),
    quo_arrow_size = rlang::enquo(arrow_size),
    quo_curvature = rlang::enquo(curvature),
    colour_scale = colour_scale,
    arrow_ends = arrow_ends, arrow_type = arrow_type, arrow_angle = arrow_angle,
    gap = gap, padding = padding, axis_position = axis_position,
    loop_size = loop_size, warn = warn
  )
}

#' Link the y axes of two side-by-side plots
#'
#' A shorthand for `plotlink(p1, p2, ..., axis = "y")`: the plots are placed
#' side by side (`p1 + p2`) and their y labels are connected.
#'
#' @inheritParams plotlink
#' @param ... Further arguments passed on to [plotlink()].
#' @return See [plotlink()].
#' @examples
#' library(ggplot2)
#' p1 <- ggplot(mtcars, aes(wt, factor(cyl))) + geom_point()
#' p2 <- ggplot(mtcars, aes(hp, factor(cyl))) + geom_point()
#' link_y(p1, p2)
#' @export
link_y <- function(p1, p2, links = NULL, ...) {
  plotlink(p1, p2, links = links, axis = "y", ...)
}

#' Link the x axes of two stacked plots
#'
#' A shorthand for `plotlink(p1, p2, ..., axis = "x")`: the plots are stacked
#' (`p1 / p2`) and the x labels of the lower plot are moved to its top so that
#' they face the x labels of the upper plot.
#'
#' Keep in mind that an x axis title of `p1` sits in the corridor and is crossed
#' by the links; remove it with `theme(axis.title.x = element_blank())` when the
#' links are not vertical.
#'
#' @inheritParams plotlink
#' @param ... Further arguments passed on to [plotlink()].
#' @return See [plotlink()].
#' @examples
#' library(ggplot2)
#' p1 <- ggplot(mtcars, aes(factor(cyl), mpg)) + geom_col() +
#'   theme(axis.title.x = element_blank())
#' p2 <- ggplot(mtcars, aes(factor(cyl), hp)) + geom_col() +
#'   theme(axis.title.x = element_blank())
#' link_x(p1, p2, links = link_table(c("4", "6", "8"), c("4", "6", "8")))
#' @export
link_x <- function(p1, p2, links = NULL, ...) {
  plotlink(p1, p2, links = links, axis = "x", ...)
}

# ---------------------------------------------------------------------------
# the shared engine
# ---------------------------------------------------------------------------

# Compose the two plots, make room for the corridor and add the links.
#
# `side_from` / `side_to` give the plot (1 or 2) each end of a link belongs to;
# `loop` flags the links that start and end on the same node. `plotlink()`
# always uses side 1 for `from` and side 2 for `to`, while the "-unique"
# variants read the side from the label itself.
plotlink_build <- function(info1, info2, links, axis, side_from, side_to,
                           loop, loop_side,
                           quo_colour, quo_linewidth, quo_linetype, quo_alpha,
                           quo_arrow_size, quo_curvature,
                           colour_scale, arrow_ends, arrow_type, arrow_angle,
                           gap, padding, axis_position, loop_size, warn) {
  n <- nrow(links)

  # The node that has to be drawn on each panel.
  node1 <- ifelse(side_from == 1L, links$from, links$to)
  node2 <- ifelse(side_to == 2L, links$to, links$from)

  # A faceted plot is linked facet by facet: the links of the relation table are
  # repeated in every pair of facets, and an end is left out when its label is
  # not drawn in that facet (with free scales, for instance).
  faceted <- info1$n_panels > 1L || info2$n_panels > 1L
  n_pairs <- if (faceted) {
    max(
      length(facet_pair_panels(info1, axis)),
      length(facet_pair_panels(info2, axis))
    )
  } else {
    1L
  }

  pos1 <- pair_positions(info1, node1, axis, n_pairs)
  pos2 <- pair_positions(info2, node2, axis, n_pairs)
  if (any(loop & loop_side == 2L)) {
    pos1[loop & loop_side == 2L, ] <- NA_real_
  }
  if (any(loop & loop_side == 1L)) {
    pos2[loop & loop_side == 1L, ] <- NA_real_
  }

  draw <- if (!faceted) {
    list(link = seq_len(n), pair = rep(1L, n))
  } else {
    ok <- !is.na(pos1) & !is.na(pos2)
    for (i in which(loop)) {
      ok[i, ] <- if (loop_side[i] == 2L) !is.na(pos1[i, ]) else !is.na(pos2[i, ])
    }
    w <- which(ok, arr.ind = TRUE)
    w <- w[order(w[, 1L], w[, 2L]), , drop = FALSE]
    list(link = w[, 1L], pair = w[, 2L])
  }

  if (faceted && warn && length(draw$link) < n * n_pairs) {
    missing <- n * n_pairs - length(draw$link)
    message(
      sprintf(
        "%d of the %d facet-specific links were dropped: their label is not drawn in that facet.",
        missing, n * n_pairs
      )
    )
  }

  frac1 <- pos1[cbind(draw$link, draw$pair)]
  frac2 <- pos2[cbind(draw$link, draw$pair)]

  # --- graphical properties ------------------------------------------------
  col <- normalize_colour(
    resolve_property(quo_colour, links, "colour", "grey30", "colour"),
    colour_scale = colour_scale
  )
  lwd <- resolve_property(quo_linewidth, links, "linewidth", 0.6, "linewidth")
  lty <- resolve_property(quo_linetype, links, "linetype", "solid", "linetype")
  alp <- resolve_property(quo_alpha, links, "alpha", 1, "alpha")
  arr_size <- resolve_property(quo_arrow_size, links, "arrow_size", 2.5, "arrow_size")
  curv <- resolve_property(quo_curvature, links, "curvature", 0, "curvature")

  if (!is.numeric(lwd)) {
    stop("`linewidth` must be numeric.", call. = FALSE)
  }
  if (!is.numeric(alp)) {
    stop("`alpha` must be numeric.", call. = FALSE)
  }
  if (!is.numeric(arr_size)) {
    stop("`arrow_size` must be numeric (millimetres).", call. = FALSE)
  }
  if (!is.numeric(curv)) {
    stop("`curvature` must be numeric.", call. = FALSE)
  }
  if (any(alp < 0 | alp > 1, na.rm = TRUE)) {
    stop("`alpha` must be between 0 and 1.", call. = FALSE)
  }
  if (any(curv < 0 | curv > 1, na.rm = TRUE)) {
    stop("`curvature` must be between 0 and 1.", call. = FALSE)
  }
  lty <- ggplot2_linetype(lty)

  if (is.numeric(loop_size)) {
    loop_size <- grid::unit(loop_size, "mm")
  }

  # `arrow_ends` is expressed in the direction from `from` to `to`, while the
  # links are always drawn from panel 1 to panel 2; an arrow at the `to` node
  # therefore sits at the end of the path only when that node is in `p2`.
  first <- rep(FALSE, n)
  last <- rep(FALSE, n)
  if (arrow_ends == "to") {
    last <- side_to == 2L
    first <- !last
  } else if (arrow_ends == "from") {
    last <- side_from == 2L
    first <- !last
  } else if (arrow_ends == "both") {
    first <- rep(TRUE, n)
    last <- rep(TRUE, n)
  }

  # A self link leaves its node and comes back to it, so "to" describes the end
  # of the loop, i.e. the stroke that returns to the node.
  if (any(loop)) {
    first[loop] <- arrow_ends %in% c("from", "both")
    last[loop] <- arrow_ends %in% c("to", "both")
  }

  # --- compose the plots and make room for the links ------------------------
  if (axis_position == "auto") {
    if (axis == "y") {
      info1$plot <- relocate_axis(info1$plot, "y", "right")
      info2$plot <- relocate_axis(info2$plot, "y", "left")
    } else {
      info2$plot <- relocate_axis(info2$plot, "x", "top")
    }
  }

  spec <- list(
    mode = axis,
    frac1 = frac1,
    frac2 = frac2,
    loop = loop[draw$link],
    loop_side = loop_side[draw$link],
    padding = padding,
    gp = list(
      col = col[draw$link],
      lwd = as.numeric(lwd[draw$link]) * .pt,
      lty = lty[draw$link],
      alpha = as.numeric(alp[draw$link])
    ),
    arrow = list(
      first = first[draw$link],
      last = last[draw$link],
      type = arrow_type,
      angle = arrow_angle,
      size = as.numeric(arr_size[draw$link])
    ),
    curvature = as.numeric(curv[draw$link]),
    loop_size = loop_size
  )

  if (faceted) {
    # The two plots keep their own grid, so they are joined as two blocks: the
    # widths (heights) of the blocks are concatenated, which keeps the panels of
    # the two plots at the same size.
    comp <- compose_facets(
      ggplot2::ggplotGrob(info1$plot),
      ggplot2::ggplotGrob(info2$plot),
      axis, gap
    )

    if (axis == "y") {
      comp$g1 <- relocate_axis_title(comp$g1, "ylab-r", "left")
      comp$g2 <- relocate_axis_title(comp$g2, "ylab-l", "right")
      comp <- recompose_facets(comp, axis)
    } else if (warn) {
      warn_x_title(comp$g1, "^xlab-b")
    }

    gt <- comp$gt

    spec$faceted <- TRUE
    spec$widths <- gt$widths
    spec$heights <- gt$heights
    if (axis == "y") {
      spec$nw1 <- length(comp$g1$widths)
      spec$w1 <- comp$g1$widths
      spec$w2 <- comp$g2$widths
      spec$h1 <- comp$g1$heights
      spec$h2 <- comp$g2$heights
      spec$label1 <- facing_axis_index(comp$g1, "r")
      spec$label2 <- facing_axis_index(comp$g2, "l")
      spec$cell1 <- pair_cells(info1, comp$g1, axis, n_pairs)[draw$pair]
      spec$cell2 <- pair_cells(info2, comp$g2, axis, n_pairs)[draw$pair]
    } else {
      spec$nh1 <- length(comp$g1$heights)
      spec$w1 <- comp$g1$widths
      spec$w2 <- comp$g2$widths
      spec$h1 <- comp$g1$heights
      spec$h2 <- comp$g2$heights
      spec$label1 <- facing_axis_index(comp$g1, "b")
      spec$label2 <- facing_axis_index(comp$g2, "t")
      spec$cell1 <- pair_cells(info1, comp$g1, axis, n_pairs)[draw$pair]
      spec$cell2 <- pair_cells(info2, comp$g2, axis, n_pairs)[draw$pair]
    }

  } else {
    # `p1 + p2` and `p1 / p2` are the compositions described in the
    # documentation; wrap_plots() is used here because patchwork only defines
    # these operators when it is attached, and `plotlink()` must also work with
    # the package namespace alone.
    pw <- if (axis == "y") {
      patchwork::wrap_plots(info1$plot, info2$plot, ncol = 2)
    } else {
      patchwork::wrap_plots(info1$plot, info2$plot, ncol = 1)
    }
    gt <- patchwork::patchworkGrob(pw)

    if (warn) {
      if (axis == "y") {
        warn_corridor(gt, axis, "width", c("guide-box-right-1", "guide-box-left-2"))
      } else {
        warn_x_title(gt)
      }
    }
    if (axis == "y") {
      gt <- relocate_axis_title(gt, "ylab-r-1", "left")
      gt <- relocate_axis_title(gt, "ylab-l-2", "right")
    }
    if (axis == "y") {
      label1 <- facing_label_cell(gt, "axis-r-1", axis, 1L, "r")
      label2 <- facing_label_cell(gt, "axis-l-2", axis, 2L, "l")
      gt <- add_corridor(gt, pos = label1, gap = gap, along = "col")
    } else {
      label1 <- facing_label_cell(gt, "axis-b-1", axis, 1L, "b")
      label2 <- facing_label_cell(gt, "axis-t-2", axis, 2L, "t")
      gt <- add_corridor(gt, pos = label1, gap = gap, along = "row")
    }

    # Cell indices are re-read after the corridor has been inserted.
    if (axis == "y") {
      label1 <- facing_label_cell(gt, "axis-r-1", axis, 1L, "r")
      label2 <- facing_label_cell(gt, "axis-l-2", axis, 2L, "l")
    } else {
      label1 <- facing_label_cell(gt, "axis-b-1", axis, 1L, "b")
      label2 <- facing_label_cell(gt, "axis-t-2", axis, 2L, "t")
    }

    spec$widths <- gt$widths
    spec$heights <- gt$heights
    spec$panel1 <- panel_cells(gt, 1L)
    spec$panel2 <- panel_cells(gt, 2L)
    spec$label1 <- label1
    spec$label2 <- label2
  }

  gt <- gtable::gtable_add_grob(
    gt,
    link_grob(spec),
    t = 1L, l = 1L, b = nrow(gt), r = ncol(gt),
    z = max(gt$layout$z) + 1L,
    clip = "off",
    name = "plotlink-links"
  )

  structure(
    gt,
    class = c("plotlink", class(gt)),
    links = links,
    axis = axis,
    spec = spec
  )
}

# ---------------------------------------------------------------------------
# helpers used by plotlink_build()
# ---------------------------------------------------------------------------

# Column (or row) of the label cell that faces the corridor. Falls back to the
# panel edge when the plot does not draw labels on that side.
facing_label_cell <- function(gt, name, axis, plot, side) {
  pos <- cell_pos(gt, name, side)
  panel <- panel_cells(gt, plot)
  if (is.null(pos)) {
    return(unname(panel[side]))
  }
  if (axis == "y") {
    extent <- gt$widths[pos]
  } else {
    extent <- gt$heights[pos]
  }
  if (!unit_takes_space(extent)) {
    return(unname(panel[side]))
  }
  pos
}

unit_takes_space <- function(u) {
  if (!grid::is.unit(u)) {
    return(FALSE)
  }
  if (identical(grid::unitType(u), "null")) {
    return(TRUE)
  }
  value <- tryCatch(as.numeric(u), error = function(e) NA_real_)
  if (is.na(value)) {
    return(TRUE)
  }
  value > 0
}

# Warn when a legend sits in the corridor and may be covered by the links.
warn_corridor <- function(gt, axis, dim, names) {
  hits <- character(0)
  for (nm in names) {
    pos <- cell_pos(gt, nm, if (dim == "width") "l" else "t")
    if (is.null(pos)) {
      next
    }
    extent <- if (dim == "width") gt$widths[pos] else gt$heights[pos]
    if (unit_takes_space(extent)) {
      hits <- c(hits, nm)
    }
  }
  if (length(hits)) {
    warning(
      sprintf(
        paste0(
          "A legend occupies the corridor that receives the links (%s).\n",
          "  Move it with `theme(legend.position = ...)` or ",
          "`plot_layout(guides = \"collect\")` if the links overlap it."
        ),
        paste(hits, collapse = ", ")
      ),
      call. = FALSE
    )
  }
}

# Move the axis title of one plot to the outer edge of the composition.
#
# Moving the axis of a plot to the facing side also moves its title there, i.e.
# right between the two label columns, where the links are drawn. The title is
# therefore moved to the opposite edge of its plot, the way it would read in a
# conventional layout. The column it leaves keeps its width, which only adds
# space inside the corridor: the links end at the labels, not at the corridor.
relocate_axis_title <- function(g, name, side = c("left", "right")) {
  side <- match.arg(side)
  i <- which(g$layout$name == name)
  if (length(i) != 1L) {
    return(g)
  }
  col <- g$layout$l[i]
  if (!unit_takes_space(g$widths[col])) {
    return(g)
  }
  title <- g$grobs[[i]]
  g$grobs[[i]] <- grid::nullGrob()
  g <- gtable::gtable_add_cols(g, g$widths[col], pos = if (side == "left") 0L else ncol(g))
  gtable::gtable_add_grob(
    g, title,
    t = g$layout$t[i], b = g$layout$b[i],
    l = if (side == "left") 1L else ncol(g),
    clip = "off", name = paste0("plotlink-title-", side)
  )
}

# TRUE when a cell matching `pattern` occupies space in the grid.
cell_takes_space <- function(grob, pattern, dim = c("width", "height")) {
  dim <- match.arg(dim)
  i <- which(grepl(pattern, grob$layout$name))
  if (!length(i)) {
    return(FALSE)
  }
  pos <- if (dim == "width") unique(grob$layout$l[i]) else unique(grob$layout$t[i])
  extent <- if (dim == "width") grob$widths[pos] else grob$heights[pos]
  any(vapply(seq_along(extent), function(k) unit_takes_space(extent[k]), logical(1)))
}

# Warn when the upper plot has an x axis title: it lies in the corridor.
warn_x_title <- function(grob, pattern = "^xlab-b-1$") {
  if (!cell_takes_space(grob, pattern, "height")) {
    return(invisible(NULL))
  }
  warning(
    paste0(
      "The x axis title of `p1` lies in the corridor and the links will cross it.\n",
      "  Remove it with `theme(axis.title.x = element_blank())`."
    ),
    call. = FALSE
  )
  invisible(NULL)
}

# Translate the linetypes accepted by ggplot2 into values understood by grid.
ggplot2_linetype <- function(x) {
  pool <- c(
    "blank", "solid", "dashed", "dotted", "dotdash", "longdash", "twodash",
    "1F", "F1", "4F", "F4", "44", "13", "24", "34", "73", "226", "12223242"
  )
  out <- x
  for (i in seq_along(x)) {
    value <- x[i]
    if (is.na(value)) {
      out[i] <- NA
      next
    }
    key <- as.character(value)
    out[i] <- if (key %in% pool) key else suppressWarnings(as.numeric(key))
  }
  out
}

#' Draw a `plotlink` object
#'
#' @param x A `plotlink` object returned by [plotlink()].
#' @param ... Ignored.
#' @return `x`, invisibly.
#' @export
print.plotlink <- function(x, ...) {
  grid::grid.newpage()
  grid::grid.draw(x)
  invisible(x)
}

#' Save a `plotlink` object to a file
#'
#' A thin wrapper around [ggplot2::ggsave()] that also works when the device is
#' not open yet, which is the usual case in a script.
#'
#' @param plot A `plotlink` object.
#' @param filename File name, with the extension choosing the device
#'   (`".png"`, `".pdf"`, `".svg"`, ...).
#' @param width,height,units,dpi Device size and resolution, as in
#'   [ggplot2::ggsave()].
#' @param bg Background colour of the device.
#' @param ... Further arguments passed on to [ggplot2::ggsave()].
#'
#' @return The file name, invisibly.
#' @examples
#' \dontrun{
#' p <- link_y(p1, p2, links = my_links)
#' save_plotlink(p, "figure.png", width = 10, height = 5)
#' }
#' @export
save_plotlink <- function(plot, filename, width = 10, height = 6,
                          units = "in", dpi = 300, bg = "white", ...) {
  if (!inherits(plot, "plotlink")) {
    stop("`plot` must be a `plotlink` object.", call. = FALSE)
  }
  no_device <- is.null(grDevices::dev.list())
  if (no_device) {
    grDevices::pdf(NULL) # a device is needed to resolve the layout units
    on.exit(grDevices::dev.off(), add = TRUE)
  }
  ggplot2::ggsave(
    filename = filename, plot = plot,
    width = width, height = height, units = units, dpi = dpi, bg = bg, ...
  )
}
