# Linking nodes that are unique to one of the two plots: the side of each end
# is read from the label itself, so links may run in either direction and a
# node may be linked to itself.

#' Link two plots whose axis labels are all different
#'
#' `link_y_unique()` and `link_x_unique()` are the counterparts of [link_y()]
#' and [link_x()] for two plots whose linked axis shares **no** label. Because
#' every node belongs to one plot only, the side of each end of a link is read
#' from the label itself instead of from the position of the table column, and
#' this unlocks three things:
#'
#' * the link always runs **from `from` to `to`**, whichever way that is:
#'   left to right, right to left, top to bottom or bottom to top. With the
#'   default `arrow_ends = "to"` the arrow head therefore always lands on the
#'   `to` node, and `arrow_ends = "both"` puts a head on each end;
#' * one node may be linked to several nodes (a fan of curves);
#' * `from` and `to` may name the **same** node: a *self link* is then drawn as
#'   a small loop that leaves the node and comes back to it, which is the usual
#'   way of showing a relation of a node with itself. The arrow head sits on the
#'   stroke that returns to the node; `loop_size` sets the radius of the loop.
#'
#' As in [plotlink()], only categorical axes can be linked, the links are
#' drawn in the corridor between the two facing label columns, and faceted plots
#' are linked facet by facet.
#'
#' @param p1,p2 [ggplot2][ggplot2::ggplot] objects; each may be faceted with
#'   [ggplot2::facet_grid()] or [ggplot2::facet_wrap()].
#' @param links A data frame with the columns `from` and `to`, usually built
#'   with [link_table()]. Each value may be the label of a node of `p1` **or**
#'   of `p2`; a value that names a node of both plots is ambiguous and is
#'   rejected (use [link_y()] / [link_x()] in that case). Extra columns can be
#'   mapped by the arguments below, exactly as in [plotlink()].
#' @param ... Further arguments passed on to [plotlink()] (`colour`,
#'   `colour_scale`, `linewidth`, `linetype`, `alpha`, `arrow_size`,
#'   `curvature`, `arrow_ends`, `arrow_type`, `arrow_angle`, `gap`, `padding`,
#'   `axis_position`, `loop_size`, `warn`). `arrow_ends` is interpreted
#'   relative to the direction from `from` to `to`, so the arrow head stays on
#'   the `to` node whichever way the link runs.
#'
#' @return A `plotlink` object, which is a [gtable][gtable::gtable] and can be
#'   drawn with `print()`, [grid::grid.draw()], [ggplot2::ggsave()] or
#'   [save_plotlink()].
#'
#' @seealso [link_y()], [link_x()], [plotlink()], [link_table()]
#'
#' @examples
#' library(ggplot2)
#'
#' genes <- data.frame(
#'   gene = paste0("gene", 1:5),
#'   enrichment = c(0.92, 0.65, 0.42, 0.35, 0.18)
#' )
#' proteins <- data.frame(
#'   protein = c("protein ff", "protein e", "protein d",
#'               "protein c", "protein a"),
#'   count = c(11, 12, 11, 12, 10)
#' )
#'
#' p1 <- ggplot(genes, aes(enrichment, factor(gene, levels = gene))) +
#'   geom_point(aes(size = enrichment), colour = "grey25") +
#'   scale_size_continuous(range = c(1, 7), guide = "none") +
#'   labs(x = "Enrichment", y = NULL)
#'
#' p2 <- ggplot(proteins, aes(count, factor(protein, levels = rev(protein)))) +
#'   geom_col(width = 0.8) +
#'   labs(x = "Count", y = NULL)
#'
#' links <- link_table(
#'   from = c("gene4", "gene4", "gene3", "gene2", "gene1"),
#'   to   = c("protein ff", "protein e", "protein d", "gene2", "protein a")
#' )
#'
#' # gene4 fans out to two proteins, gene2 is linked to itself,
#' # gene1 -> protein a reads left to right.
#' link_y_unique(p1, p2, links = links, curvature = 0.5)
#' @export
link_y_unique <- function(p1, p2, links = NULL, ...) {
  link_unique(p1, p2, links = links, axis = "y", ...)
}

#' @rdname link_y_unique
#' @export
link_x_unique <- function(p1, p2, links = NULL, ...) {
  link_unique(p1, p2, links = links, axis = "x", ...)
}

# The engine shared by the two "-unique" functions.
link_unique <- function(p1, p2, links, axis,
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
  arrow_ends <- match.arg(arrow_ends)
  arrow_type <- match.arg(arrow_type)
  axis_position <- match.arg(axis_position)

  info1 <- inspect_axis(p1, axis, "p1")
  info2 <- inspect_axis(p2, axis, "p2")

  shared <- intersect(info1$labels, info2$labels)
  if (length(shared)) {
    stop(
      sprintf(
        paste0(
          "`link_%s_unique()` needs two plots whose %s labels are all different,\n",
          "  but %s appear%s on both axes, so the side of those nodes is ambiguous.\n",
          "  Use `link_%s()` (where `from` is always a node of `p1` and `to` a ",
          "node of `p2`) instead."
        ),
        axis, axis,
        fmt_values(shared),
        if (length(shared) == 1L) "s" else "",
        axis
      ),
      call. = FALSE
    )
  }

  links <- validate_unique_links(links, axis)

  side_from <- classify_side(links$from, info1$labels, info2$labels, "from", axis)
  side_to <- classify_side(links$to, info1$labels, info2$labels, "to", axis)

  same_plot <- side_from == side_to
  self <- same_plot & links$from == links$to
  bad <- same_plot & !self
  if (any(bad)) {
    pairs <- sprintf(
      "%s -> %s (both in `p%d`)", links$from[bad], links$to[bad], side_from[bad]
    )
    stop(
      sprintf(
        paste0(
          "A link that stays inside one plot is not supported: %s.\n",
          "  A link must join a node of `p1` to a node of `p2`; the only link ",
          "inside one plot is a self link, where `from` and `to` are the same node."
        ),
        paste(pairs, collapse = ", ")
      ),
      call. = FALSE
    )
  }

  loop_side <- ifelse(self, side_from, 0L)

  plotlink_build(
    info1 = info1, info2 = info2, links = links, axis = axis,
    side_from = side_from, side_to = side_to,
    loop = self, loop_side = loop_side,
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

# A `from`/`to` table, checked for the columns the unique variants need.
validate_unique_links <- function(links, axis) {
  if (is.null(links)) {
    stop(
      sprintf(
        paste0(
          "`links` is required by `link_%s_unique()`: the two axes share no ",
          "label, so there is no default relation to guess.\n",
          "  Supply one with `link_table(from = ..., to = ...)`."
        ),
        axis
      ),
      call. = FALSE
    )
  }
  if (!is.data.frame(links)) {
    stop("`links` must be a data frame, e.g. built with `link_table()`.", call. = FALSE)
  }
  missing_cols <- setdiff(c("from", "to"), names(links))
  if (length(missing_cols)) {
    stop(
      sprintf(
        "`links` must contain a %s column.",
        paste0("`", missing_cols, "`", collapse = " and ")
      ),
      call. = FALSE
    )
  }
  if (nrow(links) == 0L) {
    stop("`links` must contain at least one row.", call. = FALSE)
  }
  links$from <- as.character(links$from)
  links$to <- as.character(links$to)
  links
}

# Which panel does a label belong to?
classify_side <- function(labels, labels1, labels2, arg, axis) {
  side <- ifelse(labels %in% labels1, 1L, ifelse(labels %in% labels2, 2L, NA_integer_))
  if (anyNA(side)) {
    stop(
      sprintf(
        paste0(
          "Unknown `%s` node(s): %s.\n",
          "  Labels of `p1` on the %s axis: %s\n",
          "  Labels of `p2` on the %s axis: %s"
        ),
        arg, fmt_values(labels[is.na(side)]),
        axis, fmt_values(labels1),
        axis, fmt_values(labels2)
      ),
      call. = FALSE
    )
  }
  side
}
