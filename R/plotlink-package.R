#' plotlink: link categorical axes of two ggplot2 plots
#'
#' `plotlink` connects the categorical labels of an axis shared by two
#' [ggplot2][ggplot2::ggplot] plots that have been composed with
#' [patchwork][patchwork::patchwork]. Links are defined by a `from`/`to`
#' table, can carry arrow heads, and expose the same graphical controls as
#' `geom_line()` aesthetics.
#'
#' @section Main functions:
#' * [plotlink()] composes the two plots and draws the links.
#' * [link_y()] links the y axis (`p1 + p2`, side by side).
#' * [link_x()] links the x axis (`p1 / p2`, stacked).
#' * [link_y_unique()] and [link_x_unique()] do the same for two plots whose
#'   labels are all different, in either direction and with self links.
#' * [link_table()] builds the `from`/`to` relation table.
#'
#' @author Baojin Zhou \email{zhoubaojin1987@@qq.com}
#'
#' @keywords internal
#' @import grid
#' @importFrom ggplot2 ggplot_build
#' @importFrom rlang enquo get_expr eval_tidy as_name is_symbol
"_PACKAGE"

#' @importFrom grid unit
#' @export
grid::unit

## usethis namespace: start
## usethis namespace: end
NULL
