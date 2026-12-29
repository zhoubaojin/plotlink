#' Link the y-axes of two arbitrary ggplots with connectors
#'
#' @description
#' `plots_link()` takes two arbitrary `ggplot` objects and draws connectors
#' between their **y-axis categories** using `patchwork` to compose the result.
#' It works with any two plots (scatter plots, box plots, bar charts, ...) whose
#' y-axis is a discrete variable.
#'
#' @author Baojin Zhou \email{zhoubaojin1987@qq.com}
#'
#' The two plots are placed side by side with a narrow "link panel" between them.
#' The link panel carries the connectors: each connector runs from a category of
#' the first plot's y-axis to the matching category of the second plot's y-axis.
#' The y-axes of all three panels are aligned so that a category sits at the same
#' vertical position in both outer plots. The y-axis labels of the two outer
#' plots face each other (like the heatmaps): the first plot's labels sit on its
#' right edge and the second plot's labels sit on its left edge.
#'
#' @param p1,p2 Two `ggplot` objects. Their y-axis should be a discrete variable
#'   (a factor or character mapped to `y`). The two plots may have different
#'   category sets; `links` defines which category of `p1` maps to which category
#'   of `p2`.
#' @param links A data frame with two columns describing the connections between
#'   the two y-axes. Each row maps a category of `p1`'s y-axis (column
#'   `link_left`, the **source** / tail) to a category of `p2`'s y-axis (column
#'   `link_right`, the **target** / head).
#' @param link_left,link_right Column names in `links` giving the `p1` and `p2`
#'   category names respectively. `link_left` is the connector's source (start)
#'   and `link_right` is its target (end).
#' @param link_type `"segment"` for straight lines (default) or `"curve"` for
#'   curved connectors.
#' @param link_arrow Logical. Whether to draw an arrow head at the **target**
#'   (`link_right`) end of each connector. Default `FALSE`.
#' @param link_arrow_length Length of the arrow head, passed to
#'   `ggplot2::arrow()`. Default `ggplot2::unit(0.15, "inches")`.
#' @param link_color Color of the connectors when a single colour is used (i.e.
#'   when `link_color_by` is `NULL`).
#' @param link_color_by Optional column name in `links` giving a grouping variable
#'   by which the connectors are coloured (with a legend).
#' @param link_palette Optional named vector of colours for the `link_color_by`
#'   groups.
#' @param link_legend_title Title of the connector legend.
#' @param show_link_legend Logical. Whether to show the connector legend. Set to
#'   `FALSE` to hide it (e.g. when the connector colour grouping is not needed
#'   in the legend). Default `TRUE`.
#' @param link_alpha Transparency of the connectors (0 to 1).
#' @param link_linewidth Width of the connectors.
#' @param link_linetype Line type of the connectors (passed to
#'   `ggplot2::geom_segment()` / `ggplot2::geom_curve()`). E.g. `"solid"`,
#'   `"dashed"`, `"dotted"`, `"dotdash"`, `"longdash"`, `"twodash"`, `"blank"`.
#' @param link_curvature Curvature used when `link_type = "curve"`.
#' @param widths Relative widths of the three panels (left plot, link panel,
#'   right plot). Default `c(4, 1, 4)`.
#' @param y_expand Expansion of the discrete y-axis (passed to
#'   `ggplot2::scale_y_discrete()`). Default `c(0, 0.6)`.
#' @param link_x_over Extension of the link panel's x-range beyond `[0, 1]`, in
#'   link-panel x units, so that the connectors reach the edges of the two
#'   neighbouring plots. Increase it if the connectors fall short of the plot
#'   edges. Default `0.5`.
#' @param align_y Logical. When `TRUE` (default), the y-axis categories are
#'   aligned across all three panels.
#' @param facet_by Optional character vector naming the column(s) in `links` that
#'   correspond to the faceting variable(s) of `p1`/`p2` (used when the input
#'   plots are faceted with `facet_grid()`/`facet_wrap()`). When supplied, the
#'   link panel is faceted the same way so the connectors align with the correct
#'   facet rows/columns. The faceting structure is taken from `p1` (which should
#'   therefore share the same facets as `p2`).
#'
#' @return A `patchwork` object (also a `ggplot`-compatible object) that can be
#'   saved with `ggplot2::ggsave()` or further composed with `patchwork`.
#'
#' @details
#' The y-axis categories are collected from `p1` and `p2` via `ggplot2::ggplot_build()`
#' and merged (preserving order, `p1` first, then any categories unique to `p2`).
#' All three panels share this common discrete scale so that matching categories
#' line up horizontally.
#'
#' @examples
#' set.seed(1)
#' d1 <- data.frame(gene = factor(paste0("gene", 1:6)), x = rnorm(6))
#' d2 <- data.frame(gene = factor(paste0("gene", 1:6)), x = rnorm(6))
#' p1 <- ggplot2::ggplot(d1, ggplot2::aes(x, gene)) + ggplot2::geom_point()
#' p2 <- ggplot2::ggplot(d2, ggplot2::aes(x, gene)) + ggplot2::geom_point()
#'
#' links <- data.frame(g1 = paste0("gene", 1:6),
#'                     g2 = paste0("gene", c(4, 5, 6, 1, 2, 3)))
#'
#' plots_link(p1, p2, links, link_left = "g1", link_right = "g2")
#' @export
plots_link <- function(
    p1,
    p2,
    links,
    link_left,
    link_right,
    link_type = c("segment", "curve"),
    link_arrow = FALSE,
    link_arrow_length = ggplot2::unit(0.15, "inches"),
    link_color = "grey60",
    link_color_by = NULL,
    link_palette = NULL,
    link_legend_title = NULL,
    show_link_legend = TRUE,
    link_alpha = 0.6,
    link_linewidth = 0.5,
    link_linetype = "solid",
    link_curvature = 0.2,
    widths = c(4, 1, 4),
    y_expand = c(0, 0.6),
    link_x_over = 0.5,
    align_y = TRUE,
    facet_by = NULL
) {
  link_type <- match.arg(link_type)

  if (!requireNamespace("patchwork", quietly = TRUE)) {
    stop("Package 'patchwork' is required by plots_link(). Install it with install.packages(\"patchwork\").")
  }

  # --- Extract y-axis categories from the two plots --------------------------
  # Works for discrete y-axes (factor / character mapped to y).
  .y_levels <- function(p) {
    built <- ggplot2::ggplot_build(p)
    # Try the first panel's y scale labels/breaks.
    scale <- built$layout$panel_params[[1]]$y
    labs <- tryCatch(scale$get_labels(), error = function(e) NULL)
    if (is.null(labs) || length(labs) == 0) {
      brks <- tryCatch(scale$get_breaks(), error = function(e) NULL)
      labs <- if (is.null(brks)) character(0) else as.character(brks)
    }
    # Remove NA / "" labels.
    labs <- labs[!is.na(labs) & nzchar(as.character(labs))]
    as.character(labs)
  }

  y1_levels <- .y_levels(p1)
  y2_levels <- .y_levels(p2)

  # Merged order: p1 categories first, then any p2 categories not yet present.
  all_levels <- unique(c(y1_levels, y2_levels))

  # --- Normalise link column names (accept bare or string) -------------------
  .col <- function(x) {
    if (is.character(x) && length(x) == 1) return(x)
    rlang::as_name(rlang::ensym(x))
  }
  .col_or_null <- function(x) {
    if (is.null(x)) return(NULL)
    .col(x)
  }
  link_left <- .col(link_left)
  link_right <- .col(link_right)
  link_color_by <- .col_or_null(link_color_by)

  # --- Detect facets ---------------------------------------------------------
  p1_faceted <- !inherits(p1$facet, "FacetNull")
  p2_faceted <- !inherits(p2$facet, "FacetNull")

  # Normalise facet_by (accept bare or string, possibly a vector).
  if (!is.null(facet_by)) {
    facet_by <- vapply(facet_by, function(x) {
      if (is.character(x) && length(x) == 1) return(x)
      rlang::as_name(rlang::ensym(x))
    }, character(1))
    names(facet_by) <- NULL
  }

  if ((p1_faceted || p2_faceted) && is.null(facet_by)) {
    stop("Input plots are faceted. Supply `facet_by` naming the column(s) in ",
         "`links` that match the faceting variable(s) of the plots.")
  }

  links <- as.data.frame(links)
  links$y_left <- factor(as.character(links[[link_left]]), levels = all_levels)
  links$y_right <- factor(as.character(links[[link_right]]), levels = all_levels)
  if (!is.null(link_color_by)) {
    links$color_grp <- as.character(links[[link_color_by]])
  }

  # --- Apply a common discrete y scale to both plots -------------------------
  # The two plots' y-axis labels are placed facing each other (like the
  # heatmaps): the first plot's y labels sit on its RIGHT side, the second
  # plot's y labels sit on its LEFT side.
  common_y <- ggplot2::scale_y_discrete(
    limits = all_levels, expand = y_expand, drop = FALSE
  )
  p1 <- p1 + ggplot2::scale_y_discrete(
    limits = all_levels, expand = y_expand, drop = FALSE, position = "right"
  )
  p2 <- p2 + ggplot2::scale_y_discrete(
    limits = all_levels, expand = y_expand, drop = FALSE, position = "left"
  )

  # --- Build the link panel --------------------------------------------------
  # Connectors span the whole link panel plus an overhang on each side so that,
  # combined with coord_cartesian(clip = "off"), they reach into the two outer
  # plots. The overhang (link_x_over) compensates for the inter-panel spacing.
  link_aes <- if (is.null(link_color_by)) {
    ggplot2::aes(x = -link_x_over, xend = 1 + link_x_over,
                 y = .data$y_left, yend = .data$y_right)
  } else {
    ggplot2::aes(x = -link_x_over, xend = 1 + link_x_over,
                 y = .data$y_left, yend = .data$y_right,
                 color = .data$color_grp)
  }

  fixed_link <- if (is.null(link_color_by)) {
    list(color = link_color, alpha = link_alpha, linewidth = link_linewidth,
         linetype = link_linetype)
  } else {
    list(alpha = link_alpha, linewidth = link_linewidth,
         linetype = link_linetype)
  }

  # Arrow head at the target end, if requested.
  if (isTRUE(link_arrow)) {
    fixed_link$arrow <- ggplot2::arrow(length = link_arrow_length)
  }

  lp <- ggplot2::ggplot(links)
  if (link_type == "segment") {
    lp <- lp + do.call(ggplot2::geom_segment,
                       c(list(mapping = link_aes), fixed_link))
  } else {
    lp <- lp + do.call(ggplot2::geom_curve,
                       c(list(mapping = link_aes, curvature = link_curvature),
                         fixed_link))
  }

  # Colour scale for the connectors.
  if (!is.null(link_color_by)) {
    if (is.null(link_palette)) {
      lp <- lp + ggplot2::scale_color_discrete(name = link_legend_title)
    } else {
      lp <- lp + ggplot2::scale_color_manual(values = link_palette,
                                             name = link_legend_title)
    }
  }

  lp <- lp +
    ggplot2::scale_x_continuous(
      limits = c(-link_x_over, 1 + link_x_over), expand = c(0, 0)
    ) +
    common_y +
    ggplot2::coord_cartesian(clip = "off") +
    ggplot2::theme_void() +
    ggplot2::theme(
      legend.position = if (show_link_legend) "right" else "none"
    )

  # --- Replicate the facet structure on the link panel ----------------------
  # When the input plots are faceted, the link panel must be faceted the same
  # way so that its connectors land on the correct facet rows/columns. We copy
  # the facet object from p1; the quosures reference facet variable names that
  # must also exist in `links` (guaranteed by `facet_by`).
  if (p1_faceted) {
    lp$facet <- p1$facet
  }

  # --- Compose with patchwork ------------------------------------------------
  combo <- p1 + lp + p2 + patchwork::plot_layout(widths = widths)

  combo
}
