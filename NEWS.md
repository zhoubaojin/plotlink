# plotlink 0.3.1

* Documentation only, no change to the code. The README now walks through the
  two application examples in more detail:
  - heat maps: a second example where the proteome detected only five of the
    eight transcripts (`NA` rows, `scale_y_discrete(drop = FALSE)`, links built
    from the detected genes only), plus a checklist for heat maps;
  - enrichment panels: how to build the `from`/`to` table from real
    `enrichKEGG()` output with `merge()`, a dot-plot version whose links are
    coloured by the contrast in which a term is more significant, and notes on
    mirrored axes, arrow heads and legends.
* The `link_y_unique()` example is now self-contained (it defines `r1` and
  `r2`), every code chunk of the README was executed and checked.
* New figures: `man/figures/example-heatmap-missing.png` and
  `man/figures/example-kegg-dot.png`, both produced by
  `data-raw/make-figures.R`.

# plotlink 0.3.0

* Faceted plots are now supported by `plotlink()`, `link_y()`, `link_x()`,
  `link_y_unique()` and `link_x_unique()`. A faceted plot is linked facet by
  facet: the first facet of `p1` with the first facet of `p2`, the second with
  the second, and so on, counted along the linked axis (panel rows for a y link,
  panel columns for an x link). A plot with fewer facets reuses its last one, a
  label that a facet does not draw (free scales) is skipped with a message, and
  `facet_grid()` and `facet_wrap()` both work. The two panels are kept at the
  same size, even when only one of them carries a strip.
* A faceted composition is assembled as two blocks instead of a single patchwork
  grid, because a faceted plot is a grid of panels; the corridor, the link
  geometry and the arrow heads are unchanged.
* The y axis title of each plot is moved to the outer edge of the figure: moving
  the axis to the facing side also moved its title into the corridor, where the
  links crossed it.

# plotlink 0.2.1

* Arrow heads are now filled triangles by default (`arrow_type = "closed"`), the
  usual style of CellChat network figures; `"open"` is still available.
* Self links of `link_y_unique()` and `link_x_unique()` carry an arrow head too,
  placed on the stroke that returns to the node; their default `loop_size` grew
  to `unit(2.5, "mm")` so that the loop reads well under a filled head.
* Link properties accept an expression of the columns of `links`
  (`linewidth = strength * 0.9`, `alpha = 0.3 + 0.7 * weight`), evaluated the
  way ggplot2 evaluates an aesthetic, in addition to a constant or a bare column
  name.
* README: new "Applications" section, with a transcriptome-versus-proteome
  heat-map example where the links show which genes keep the direction of their
  change and which flip it, and a KEGG example where only the terms shared by
  two drug contrasts are linked (`arrow_ends = "none"`) between two mirrored
  back-to-back bar panels (`scale_x_reverse()` on the left one).

# plotlink 0.2.0

* New `link_y_unique()` and `link_x_unique()` for two plots whose linked axis
  shares no label. The side of each end is read from the label itself, so a
  link runs from `from` to `to` in either direction, one node can fan out to
  several nodes, and a link whose `from` and `to` are the same node is drawn as
  a small loop (`loop_size`) whose returning stroke carries the arrow head.
* `curvature` now draws a Sankey-like Bezier sigmoid: the link leaves both
  nodes horizontally, and the value is the share of the horizontal distance used
  by the two control points (`0` = straight, `0.5` = classic S-curve).
* Arrow heads are placed relative to the direction from `from` to `to`
  (`arrow_ends = "to"` lands on the `to` node even when the link runs right to
  left), and can differ from link to link.
* Breaking: `ncp` was removed, as the curved links are now Bezier curves;
  `curvature` is restricted to `[0, 1]`.

# plotlink 0.1.0

* First release.

* `plotlink()` composes two ggplot2 plots with patchwork and links the
  categorical labels of their y axes (`p1 + p2`) or of their x axes
  (`p1 / p2`), with the shorthands `link_y()` and `link_x()`.
* `link_table()` builds the `from`/`to` relation table; any extra column can be
  mapped by `colour`, `linewidth`, `linetype`, `alpha`, `arrow_size` and
  `curvature`, so that a property varies from link to link like a `geom_line()`
  aesthetic.
* Arrow heads (`arrow_ends`, `arrow_type`, `arrow_angle`, `arrow_size`),
  straight or curved links, configurable corridor width (`gap`) and label
  padding (`padding`).
* The links start after the longest label of the first plot and end before the
  longest label of the second plot, and are positioned at draw time so they
  stay aligned at any output size.
* Continuous axes are rejected with an explanatory error; single-panel plots
  only.
* `save_plotlink()` saves a `plotlink` object to png, pdf, svg, ... through
  `ggplot2::ggsave()`.
