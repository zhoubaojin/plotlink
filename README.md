# plotlink

**Author:** Baojin Zhou · **Email:** zhoubaojin1987@qq.com

`plotlink` is an R package providing `plots_link()`: based on **patchwork**, it places two **arbitrary `ggplot` objects** (scatter plots, box plots, bar charts, heatmaps, etc.) side by side and connects their **y-axis categories** with linking lines or curves. The link relationships are defined externally by the user (a two-column data frame).

Dependencies: `ggplot2`, `dplyr`, `tidyr`, `rlang`, `grid`, `patchwork`.

---

## `plots_link()`: link the y-axes of two arbitrary ggplots

Use `patchwork` to place two **arbitrary ggplots** side by side, and draw straight lines or curves in the middle "link panel" to connect the **y-axis categories** of the two sides. The y-axis category sets of the two plots can be identical or different (`links` defines the mapping). The y-axis labels of the two plots are placed **facing each other** (like the heatmaps): the first plot's labels sit on the right, the second plot's labels sit on the left.

### Installation

```r
install.packages("C:/path/to/plotlink", repos = NULL, type = "source")
```

### Quick start

```r
library(plotlink)
library(ggplot2)

set.seed(1)
cats <- paste0("gene", 1:6)
d1 <- data.frame(gene = factor(cats, levels = cats), x = rnorm(6))
d2 <- data.frame(gene = factor(cats, levels = cats), x = rnorm(6))

p1 <- ggplot(d1, aes(x, gene)) + geom_point()
p2 <- ggplot(d2, aes(x, gene)) + geom_point()

links <- data.frame(g1 = cats, g2 = cats[c(4, 5, 6, 1, 2, 3)])

plots_link(p1, p2, links, link_left = "g1", link_right = "g2")
```

### Colour by a variable + curve + arrow

```r
links <- data.frame(
  g1 = cats,
  g2 = cats[c(4, 5, 6, 1, 2, 3)],
  grp = c("up", "up", "up", "down", "down", "down")
)

plots_link(p1, p2, links,
  link_left = "g1", link_right = "g2",
  link_type = "curve",
  link_color_by = "grp",
  link_palette = c(up = "#d7191c", down = "#2b83ba"),
  link_legend_title = "Direction",
  link_arrow = TRUE
)
```

> If you do not need the connector legend, set `show_link_legend = FALSE` to hide it (colours are still applied, only the legend is hidden).

### Faceting support (facet_grid / facet_wrap)

When both plots are faceted with `facet_grid()` / `facet_wrap()`, the link panel must be faceted the same way. Use `facet_by` to name the column(s) in `links` that correspond to the faceting variable(s):

```r
# Two facet_grid plots
d1f <- data.frame(gene = rep(paste0("gene", 1:5), each = 2),
                  x = rnorm(10), grp = rep(c("A", "B"), 5))
p1f <- ggplot(d1f, aes(x, gene)) + geom_point() + facet_grid(rows = vars(grp))
p2f <- ggplot(d1f, aes(x, gene)) + geom_point() + facet_grid(rows = vars(grp))

# links must include the faceting column grp
linksf <- data.frame(g1 = paste0("gene", 1:5),
                     g2 = paste0("gene", c(4, 5, 1, 2, 3)),
                     grp = "A")  # draw connectors in the A facet only

plots_link(p1f, p2f, linksf, link_left = "g1", link_right = "g2",
           facet_by = "grp")
```

> Note: the faceting structure is taken from `p1`, so `p1` and `p2` should use the same facets; the column name(s) passed to `facet_by` must match the faceting variable name(s).

### Main arguments

| Argument | Description |
|----------|-------------|
| `p1`, `p2` | Two arbitrary `ggplot` objects (y-axis is a discrete variable) |
| `links` | A two-column data frame of connections (left category ↔ right category; left is the source, right is the target) |
| `link_left`, `link_right` | Column names in `links` for the two sides (source / target) |
| `link_type` | `"segment"` straight lines / `"curve"` curved connectors |
| `link_arrow` | Whether to draw an arrow head at the **target** (`link_right`) end (default `FALSE`) |
| `link_arrow_length` | Arrow head length (`ggplot2::unit`, default `unit(0.15, "inches")`) |
| `link_color` / `link_color_by` | Single colour / colour by a grouping variable |
| `link_palette` / `link_legend_title` | Colour palette for groups / legend title |
| `show_link_legend` | Whether to show the connector legend (default `TRUE`; set `FALSE` to hide) |
| `link_alpha` / `link_linewidth` / `link_linetype` | Connector transparency / width / line type |
| `link_curvature` | Curvature of the curved connectors |
| `widths` | Relative widths of the three panels (default `c(4, 1, 4)`) |
| `link_x_over` | Extension of the connectors toward the two plot edges (default `0.5`) |
| `y_expand` | Expansion of the discrete y-axis (default `c(0, 0.6)`) |
| `facet_by` | Column name(s) in `links` matching the faceting variable(s) when faceted |

---

## Design notes

- `plots_link()` composes three panels (left plot + link panel + right plot): the left plot's y-axis labels sit on the right, the right plot's y-axis labels sit on the left, facing each other; all three panels share the same discrete y scale so that matching categories sit at the same vertical position, and the link panel carries the connectors.
- Connector direction: `link_left` is the source (start), `link_right` is the target (end); an arrow head can be added at the target end.

---

## Author

Baojin Zhou — zhoubaojin1987@qq.com
