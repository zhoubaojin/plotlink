# plotlink


**Connect the categorical axes of two ggplot2 plots.**

`plotlink` composes two [ggplot2](https://ggplot2.tidyverse.org) plots with
[patchwork](https://patchwork.data-imaginist.com) and draws link lines —
optionally with arrow heads — between the **categorical** labels of an axis
shared by the two plots. The relation between the two axes is described by a
small `from`/`to` table, and every graphical property of a link (colour, line
width, line type, transparency, arrow head size, curvature) can either be a
constant or be driven by a column of that table, exactly like an aesthetic of
`geom_line()`.

```r
p <- link_y(p1, p2, links = links, colour = regulation, arrow_size = 3)
```

Author and maintainer: **Baojin Zhou** <zhoubaojin1987@qq.com>.

## Installation

```r
# install.packages("remotes")
remotes::install_github("zhoubaojin/plotlink")
```

The package needs R >= 4.1, ggplot2 >= 3.5 and patchwork >= 1.2.

## The four layouts

| function | composition | linked axis | node labels |
|---|---|---|---|
| `link_y()` | `p1 + p2` (side by side) | the **y** axis | `from` in `p1`, `to` in `p2` |
| `link_x()` | `p1 / p2` (stacked) | the **x** axis | `from` in `p1`, `to` in `p2` |
| `link_y_unique()` | `p1 + p2` (side by side) | the **y** axis | each label belongs to one plot only |
| `link_x_unique()` | `p1 / p2` (stacked) | the **x** axis | each label belongs to one plot only |

The first two are the ones to use when the two plots share their labels; the
`-unique` variants are explained
[below](#unique-nodes-both-directions-and-self-links).

`link_y()` and `link_x()` are shorthands for
`plotlink(p1, p2, axis = "y")` and `plotlink(p1, p2, axis = "x")`; both
compositions are the ones produced by the `+` and `/` operators of patchwork.

### Linking the y axes (`p1 + p2`)

![](man/figures/example-y.png)

```r
library(ggplot2)
library(plotlink)

genes <- data.frame(
  gene = paste0("gene", 1:6),
  enrichment = c(0.28, 0.65, 0.42, 0.92, 0.18, 0.35)
)
proteins <- data.frame(
  protein = c("protein ff", "protein e", "protein d",
              "protein c", "protein bbb", "protein a"),
  count = c(11, 12, 11, 12, 11, 10),
  regulation = c("up", "down", "up", "down", "up", "down")
)

p1 <- ggplot(genes, aes(enrichment, factor(gene, levels = gene))) +
  geom_point(aes(size = enrichment), colour = "grey25") +
  scale_size_continuous(range = c(0.5, 7), guide = "none") +
  labs(x = "Enrichment", y = NULL) +
  theme_bw()

p2 <- ggplot(proteins, aes(count, factor(protein, levels = rev(protein)))) +
  geom_col(aes(fill = regulation), width = 0.85) +
  scale_fill_manual(values = c(up = "#F8766D", down = "#00BFC4"), guide = "none") +
  labs(x = "Count", y = NULL) +
  theme_bw()

links <- link_table(
  from = c("gene6", "gene5", "gene4", "gene3", "gene2", "gene1"),
  to   = c("protein ff", "protein e", "protein d",
           "protein c", "protein bbb", "protein a"),
  regulation = c("up", "down", "up", "down", "up", "down")
)

p <- link_y(
  p1, p2,
  links = links,
  colour = regulation,                                   # mapped to a column
  colour_scale = c(up = "#F8766D", down = "#00BFC4"),    # same colours as the bars
  linewidth = 1.1,                                       # constant
  alpha = 0.75,
  arrow_size = 3,
  curvature = 0.5,                                       # Sankey-like S-curve
  gap = unit(2.2, "cm")
)

save_plotlink(p, "figure.png", width = 9.5, height = 4.8)
```

The y labels of `p1` are moved to its right side and the y labels of `p2` to
its left side, so both label columns face the corridor in which the links are
drawn.

### Linking the x axes (`p1 / p2`)

![](man/figures/example-x.png)

```r
q1 <- ggplot(mtcars, aes(factor(cyl), mpg)) +
  geom_col(fill = "grey40", width = 0.7) +
  labs(x = NULL, y = "Miles per gallon") + theme_bw()

q2 <- ggplot(mtcars, aes(factor(cyl), hp)) +
  geom_col(fill = "tomato", width = 0.7) +
  labs(x = NULL, y = "Horsepower") + theme_bw() +
  theme(axis.title.x = element_blank())

p <- link_x(
  q1, q2,
  links = link_table(from = c("4", "6", "8"), to = c("4", "6", "8"),
                     weight = c(0.8, 1.4, 2.0)),
  linewidth = weight,
  colour = "steelblue",
  arrow_size = 2.8,
  gap = unit(1.5, "cm")
)
```

Here the x labels of `p2` are moved to the top of `p2`, so they sit right
below the x labels of `p1` and the links run vertically through the corridor.

## Applications

`plotlink` answers a question that two separate panels cannot: *which entity of
the left panel corresponds to which entity of the right panel, and how do they
differ?* Typical uses:

* **Two omics heatmaps of the same genes or proteins**, where the links say
  whether the two data sets agree or disagree for each feature — and, with a
  different colour, which features the second data set never detected
  ([example](#linking-two-omics-heatmaps)).
* **Cluster membership across two analyses** — a protein cluster of panel 1
  against the pathway/GO term it was annotated with in panel 2, or the same
  samples grouped by two clustering methods.
* **A quantitative panel and a categorical panel** — a bubble plot of effect
  size next to the regulation status, the subcellular localisation or the
  drug-response class of the same genes.
* **Two enrichment panels** (drug1 vs control, drug2 vs control), where a link
  marks the pathways shared by both contrasts and the contrast-specific ones
  stay unlinked — as mirrored bars, or as dot plots whose links are coloured by
  the contrast in which the term is more significant
  ([example](#overlapping-kegg-terms-of-two-drug-contrasts)).
* **Communication or regulatory networks** (CellChat-style): ligand → receptor
  between two cell groups, transcription factor → target, kinase → substrate,
  including one-to-many fans, links that point backwards, and self links, with
  `link_y_unique()` / `link_x_unique()`.
* **Faceted comparisons** — the same relation shown separately in every facet,
  for instance one gene set measured in several tissues, doses or batches
  ([example](#facets)).
* **Mapping tables between identifiers** — gene symbol → protein isoform,
  probe → transcript, sample ID → group, when the two panels do not share a
  label at all.

### Linking two omics heatmaps

The same ten genes measured in a transcriptome (left) and a proteome (right).
Both panels are `geom_tile()` heat maps with the genes on the y axis, so the
links run horizontally from each gene to itself in the other data set. The
`relation` column records whether the two data sets change in the **same**
direction or in **opposite** directions between control and treatment, and that
column drives both the colour and (through `strength`) the width of each link.

![](man/figures/example-heatmap.png)

```r
genes <- paste0("G", sprintf("%02d", 1:10))

## log2 fold change (treated vs control) of the same genes in the two data sets
fc_rna  <- c(-2.1, -1.6, 1.4, 2.3, -2.6, 1.8, 2.0, -1.9, 1.5, -1.2)
fc_prot <- c(-2.1, -1.6, 1.4, 2.3, -2.6, 1.8, 2.0,  1.9, -1.5, 1.2)

tiles <- function(fc) {
  data.frame(
    gene   = rep(genes, times = 4),
    sample = factor(rep(c("ctrl1", "ctrl2", "trt1", "trt2"), each = 10),
                    levels = c("ctrl1", "ctrl2", "trt1", "trt2")),
    z      = as.vector(outer(fc, c(-0.6, -0.6, 0.6, 0.6), "*"))
  )
}

heat <- function(d, xlab, legend = "none") {
  ggplot(d, aes(sample, factor(gene, levels = rev(genes)), fill = z)) +
    geom_tile(colour = "white", linewidth = 0.5) +
    scale_fill_gradient2(low = "#2166AC", mid = "white", high = "#B2182B",
                         limits = c(-2, 2), guide = legend) +
    scale_x_discrete(expand = c(0, 0)) +
    scale_y_discrete(expand = c(0, 0)) +
    labs(x = xlab, y = NULL) +
    theme_bw() +
    theme(panel.grid = element_blank(),
          legend.position = if (legend == "none") "none" else "left")
}

h1 <- heat(tiles(fc_rna),  "RNA-seq",  legend = "colourbar")
h2 <- heat(tiles(fc_prot), "Proteomics")

link_y(
  h1, h2,
  links = link_table(
    from     = genes,
    to       = genes,
    relation = ifelse(sign(fc_rna) == sign(fc_prot),
                      "same direction", "opposite"),
    strength = pmin(abs(fc_rna), abs(fc_prot))
  ),
  colour       = relation,                                 # mapped
  colour_scale = c("same direction" = "#457B9D", "opposite" = "#E63946"),
  linewidth    = strength * 0.9,                           # expression
  alpha        = 0.9,
  arrow_size   = 2.4,
  gap          = unit(2.2, "cm")
)
```

Reading the figure: the seven upper genes keep the sign of their fold change in
both data sets and get a blue link, `G08`–`G10` flip sign and get a red one —
the classic mRNA–protein discordance. The width of a link follows
`strength = min(|log2 FC|)` of the two data sets, so the widest links are
`G05` (2.6), `G04` (2.3) and `G01` (2.1), the genes whose change is the most
consistent between transcriptome and proteome.

#### When the proteome is missing some genes

A proteome rarely covers every transcript. In the next figure eight genes were
quantified in the transcriptome but only five of them in the proteome, so the
proteome panel keeps three empty rows and those three genes carry **no link at
all**. Absence is not the same statement as discordance, and the figure keeps
the two apart: an unlinked row means *not measured*, a red link means *measured
and going the other way*.

![](man/figures/example-heatmap-missing.png)

```r
genes_m   <- paste0("G", sprintf("%02d", 1:8))
fc_rna_m  <- c(2.6, -2.2, 1.9, -1.4, 2.9, -2.5, 1.1, -0.8)
fc_prot_m <- c(2.4, -2.0, 1.6,   NA, 2.7,   NA, -1.1,  NA)   # NA: not detected

## one row per detected gene, one column per sample
tiles_of <- function(fc, samples) {
  keep <- which(!is.na(fc))
  mult <- c(ctrl1 = -0.45, ctrl2 = -0.40, ctrl3 = -0.50,
            trt1  =  0.45, trt2  =  0.50, trt3  =  0.40)[samples]
  data.frame(
    gene   = rep(genes_m[keep], times = length(samples)),
    sample = factor(rep(samples, each = length(keep)), levels = samples),
    z      = as.vector(outer(fc[keep], mult))
  )
}

heat_m <- function(d, xlab, legend = "none") {
  ggplot(d, aes(sample, factor(gene, levels = rev(genes_m)), fill = z)) +
    geom_tile(colour = "white", linewidth = 0.6) +
    scale_fill_gradient2(low = "#2166AC", mid = "white", high = "#B2182B",
                         limits = c(-1.6, 1.6), breaks = c(-1.5, 0, 1.5),
                         guide = legend) +
    scale_x_discrete(expand = c(0, 0)) +
    scale_y_discrete(expand = c(0, 0), drop = FALSE) +   # keep the empty rows
    labs(x = xlab, y = NULL) +
    theme_bw() +
    theme(panel.grid = element_blank(),
          legend.position = if (legend == "none") "none" else "left")
}

m1 <- heat_m(tiles_of(fc_rna_m,
                      c("ctrl1", "ctrl2", "ctrl3", "trt1", "trt2", "trt3")),
             "RNA-seq (8 genes)", legend = "colourbar")
m2 <- heat_m(tiles_of(fc_prot_m, c("ctrl1", "ctrl2", "trt1", "trt2")),
             "Proteomics (5 detected)")

## only a detected gene can be linked
detected <- genes_m[!is.na(fc_prot_m)]
i <- match(detected, genes_m)

link_y(
  m1, m2,
  links = link_table(
    from     = detected,
    to       = detected,
    relation = ifelse(sign(fc_rna_m[i]) == sign(fc_prot_m[i]),
                      "same direction", "opposite"),
    strength = pmin(abs(fc_rna_m[i]), abs(fc_prot_m[i]))
  ),
  colour       = relation,
  colour_scale = c("same direction" = "#457B9D", "opposite" = "#E63946"),
  linewidth    = strength * 0.9,
  alpha        = 0.9,
  curvature    = 0,          # straight links: both rows are the same gene
  arrow_size   = 2.4,
  gap          = unit(2.2, "cm")
)
```

`G04`, `G06` and `G08` are the genes the proteome never detected, so they stay
unlinked; the five links belong to the genes measured in both data sets, four of
them agree in sign and `G07` is the single discordant one. The panel widths
differ (six samples against four) and that is fine — the links follow the panel
geometry, not the number of columns.

Two settings make this work: `scale_y_discrete(drop = FALSE)` keeps the three
undetected rows so both panels list the same genes in the same order, and the
`links` table is built from `detected`, so `plotlink()` is never asked for a
node that does not exist (which would be an error, not an empty link).

#### Practical notes for heat maps

* put `guide = "none"` on the second plot, and move the colour bar of the first
  one away from the corridor (`legend.position = "left"` here), otherwise the
  bar shares the strip where the links are drawn;
* keep both panels' rows in the same order if you want the links to run
  straight, and let them cross otherwise — `plotlink()` does not reorder the
  panels for you, it only maps what the `links` table says;
* the two panels do not need the same number of rows or columns: rows are the
  linked axis and follow the scale, columns are free;
* for a publication figure, standardise per gene (`z` above is a fold change
  times the per-sample multiplier) and set `limits` explicitly, so the two
  panels share one colour scale;
* `save_plotlink(p, "heatmap.png", width = 7, height = 4)` keeps the geometry;
  links are resolved at drawing time, so any size is safe.


### Overlapping KEGG terms of two drug contrasts

Two enrichment panels, `drug1 vs control` and `drug2 vs control`, with
`-log10(p)` on the x axis and the KEGG term on the y axis. Some terms are
enriched in both contrasts, some in only one. The shared terms are joined by a
line and the contrast-specific ones are simply left unlinked, so the reader sees
at a glance *what is common* and *what is unique* to each drug — and the crossing
of the lines shows that a shared term moves up or down the ranking.
`arrow_ends = "none"` is the right choice here: the two panels are not a flow,
the link only states "same term".

The two panels are **mirrored** (a back-to-back or "butterfly" bar plot): the x
axis of the left plot is reversed with `scale_x_reverse()`, so both bars start at
0 next to the corridor and grow away from it. This is a property of the two
`ggplot` objects, not of the linking — `plotlink` only joins the labels, so any
orientation you like is allowed.

![](man/figures/example-kegg.png)

```r
kegg1 <- data.frame(
  term = c("Cell cycle", "p53 signaling pathway", "Apoptosis",
           "DNA replication", "MAPK signaling pathway", "Focal adhesion",
           "Oxidative phosphorylation", "Glycolysis / Gluconeogenesis",
           "Ribosome"),
  logp = c(12.4, 10.8, 9.6, 8.1, 6.4, 5.2, 4.3, 3.4, 2.6)
)
kegg2 <- data.frame(
  term = c("TNF signaling pathway", "Apoptosis", "MAPK signaling pathway",
           "PI3K-Akt signaling pathway", "Cell cycle", "Focal adhesion",
           "Wnt signaling pathway", "Proteasome"),
  logp = c(11.9, 10.2, 8.7, 7.5, 6.1, 4.8, 3.9, 2.7)
)

## terms are shown from the most to the least significant one; `mirror` turns
## the x axis round, so that this panel grows towards the left
bars <- function(d, contrast, mirror = FALSE) {
  d$term <- factor(d$term, levels = rev(d$term))
  g <- ggplot(d, aes(logp, term)) +
    geom_col(fill = "#5B8FA8", width = 0.72) +
    labs(title = contrast, x = expression(-log[10]~italic(p)), y = NULL) +
    theme_bw() +
    theme(panel.grid.minor = element_blank(),
          plot.title = element_text(size = 10, face = "plain",
                                    hjust = if (mirror) 1 else 0))
  if (mirror) {
    g + geom_text(aes(label = sprintf("%.1f", logp)), hjust = 1.2, size = 3) +
      scale_x_reverse(limits = c(15, 0), breaks = c(0, 5, 10, 15),
                      expand = expansion(mult = c(0.01, 0)))
  } else {
    g + geom_text(aes(label = sprintf("%.1f", logp)), hjust = -0.2, size = 3) +
      scale_x_continuous(limits = c(0, 15), breaks = c(0, 5, 10, 15),
                         expand = expansion(mult = c(0, 0.01)))
  }
}

k1 <- bars(kegg1, "drug1 vs control", mirror = TRUE)   # zero at the inner edge
k2 <- bars(kegg2, "drug2 vs control")                  # zero at the inner edge

## only the terms found in both contrasts get a link
shared <- intersect(kegg1$term, kegg2$term)

link_y(
  k1, k2,
  links = link_table(from = shared, to = shared),
  colour   = "grey35",
  linewidth = 0.9,
  arrow_ends = "none",     # same term, no direction implied
  curvature  = 0.5,        # Sankey-like curves
  gap        = unit(2.4, "cm")
)
```

In the figure `Cell cycle` is the top term of `drug1` but only the fifth of
`drug2`, while `Apoptosis`, `MAPK signaling pathway` and `Focal adhesion` are
shared too; `p53 signaling pathway`, `DNA replication`, `Ribosome`,
`TNF signaling pathway`, `PI3K-Akt signaling pathway`, `Wnt signaling pathway`
and `Proteasome` belong to one contrast only and carry no link.

Because the two zero lines face each other, the length of a bar also reads as a
*relative* enrichment between the two drugs, and the links stay short and
horizontal for the terms whose ranking hardly changes.

#### Building the relation table from real enrichment results

The two term tables usually come out of `clusterProfiler::enrichKEGG()` and are
far too long to be typed by hand, so let `merge()` do the bookkeeping: it keeps
the terms present in **both** tables, pairs the two statistics and returns
exactly the columns `plotlink()` needs. Terms that are unique to one contrast
simply never enter the table and therefore never get a link.

```r
## kegg1, kegg2: the data frames of the two bar panels above
both <- merge(kegg1, kegg2, by = "term", suffixes = c("_1", "_2"))

k1 <- bars(kegg1, "drug1 vs control", mirror = TRUE)
k2 <- bars(kegg2, "drug2 vs control")

link_y(
  k1, k2,
  links = link_table(
    from     = both$term,
    to       = both$term,
    stronger = ifelse(both$logp_1 >= both$logp_2, "drug1", "drug2"),
    delta    = abs(both$logp_1 - both$logp_2)
  ),
  colour       = stronger,                       # mapped, no arrow needed
  colour_scale = c(drug1 = "#7570B3", drug2 = "#1B9E77"),
  linewidth    = 0.6 + delta * 0.2,              # expression of two columns
  arrow_ends   = "none",
  curvature    = 0.5,
  gap          = unit(2.4, "cm")
)
```

`merge()` sorts the rows by `term`, which is harmless — the links are drawn in
whatever order the table lists them, and the two panels keep their own order.

One caveat about colour: `colour` has to resolve to colour names or hex values.
A **numeric** column is not turned into a gradient, so classify a continuous
quantity first (`cut()`, or three classes via `ifelse()` as above). The same
holds for `linetype`, which needs a grid/ggplot2 line type per link.

#### A dot-plot version

Bars are not the only option: the next figure shows the same two contrasts as
dot plots, with `size` following the number of genes and `colour` following
`-log10(p)`. The links now say something about *strength*: a term is linked in
purple when it is more significant in `drug1` and in green when it is more
significant in `drug2`, and the width of the link grows with the size of that
difference.

![](man/figures/example-kegg-dot.png)

```r
## the same two contrasts, with short term names so that the corridor stays
## narrow; keep the full KEGG names in your own figure
kegg1_d <- data.frame(
  term  = c("Cell cycle", "p53 pathway", "Apoptosis", "DNA replication",
            "MAPK pathway", "Focal adhesion", "OXPHOS", "Ribosome"),
  logp  = c(12.4, 10.8, 9.6, 8.1, 6.4, 5.2, 4.3, 2.6),
  count = c(9, 6, 7, 5, 11, 8, 4, 12)
)
kegg2_d <- data.frame(
  term  = c("TNF pathway", "Apoptosis", "MAPK pathway", "PI3K-Akt",
            "Cell cycle", "Focal adhesion", "Proteasome"),
  logp  = c(11.9, 10.2, 8.7, 7.5, 6.1, 4.8, 2.7),
  count = c(7, 8, 10, 12, 5, 6, 3)
)

dots <- function(d, contrast, mirror = FALSE, legend = "left") {
  d$term <- factor(d$term, levels = rev(d$term))
  g <- ggplot(d, aes(logp, term)) +
    geom_segment(aes(x = 0, xend = logp, yend = term),
                 colour = "grey88", linewidth = 0.4) +
    geom_point(aes(size = count, colour = logp)) +
    scale_size_continuous(range = c(1.2, 5.5), breaks = c(4, 8, 12),
                          name = "Gene count") +
    scale_colour_gradient(low = "#F4A582", high = "#B2182B", limits = c(0, 13),
                          name = expression(-log[10]~italic(p))) +
    labs(title = contrast, x = expression(-log[10]~italic(p)), y = NULL) +
    theme_bw() +
    theme(panel.grid.minor = element_blank(),
          legend.position = legend,
          plot.title = element_text(hjust = if (mirror) 1 else 0))
  if (mirror) {
    g + scale_x_reverse(limits = c(14, 0), breaks = c(0, 5, 10))
  } else {
    g + scale_x_continuous(limits = c(0, 14), breaks = c(0, 5, 10))
  }
}

d1 <- dots(kegg1_d, "drug1 vs control", mirror = TRUE)   # zero at the inner edge
d2 <- dots(kegg2_d, "drug2 vs control", legend = "none")

both <- merge(kegg1_d[, c("term", "logp")], kegg2_d[, c("term", "logp")],
              by = "term", suffixes = c("_1", "_2"))

link_y(
  d1, d2,
  links = link_table(
    from     = both$term,
    to       = both$term,
    stronger = ifelse(both$logp_1 >= both$logp_2,
                      "more significant in drug1", "more significant in drug2"),
    delta    = abs(both$logp_1 - both$logp_2)
  ),
  colour       = stronger,
  colour_scale = c("more significant in drug1" = "#7570B3",
                   "more significant in drug2" = "#1B9E77"),
  linewidth    = 0.6 + delta * 0.22,
  alpha        = 0.9,
  arrow_ends   = "none",
  curvature    = 0.5,
  gap          = unit(2.4, "cm")
)
```

Only the four shared terms (`Cell cycle`, `Apoptosis`, `MAPK pathway`,
`Focal adhesion`) are linked; `p53 pathway`, `DNA replication`, `OXPHOS` and
`Ribosome` are unique to `drug1`, `TNF pathway`, `PI3K-Akt` and `Proteasome` to
`drug2`. `Cell cycle` drops from the top of `drug1` to the fifth place of
`drug2`, so its link is the steepest and the widest.

#### Practical notes for enrichment panels

* give both panels the **same x limits** (`limits = c(0, 14)` above); otherwise
  the two sides are not comparable and the length of a link means nothing;
* `scale_x_reverse()` is what makes the panels mirror each other — the corridor
  then sits between the two zero lines;
* use `arrow_ends = "none"` unless the two panels really describe a flow: here
  a link only states "same term", and an arrow head would invent a direction;
* when there are many terms, link the shared ones only (`merge()` above); the
  remainder of the corridor stays empty and reads as "unique to this contrast";
* keep the legends out of the corridor — `legend.position = "left"` on `p1` and
  `legend.position = "none"` on `p2` (the shared scales are identical anyway);
* a link stops at the left edge of the *longest* label of `p2`, so terms of very
  uneven length leave a gap in front of the short ones — shorten the names
  (as in the dot plot above) or accept the gap.


## Facets

A faceted plot is linked **facet by facet**: the first facet of `p1` with the
first facet of `p2`, the second with the second, and so on. Inside every pair
the links are the ones of the relation table, so the figure answers the same
question in each facet instead of averaging the facets away.

![](man/figures/example-facet.png)

```r
## six genes measured in two tissues, log2 fold change of each data set
genes   <- paste0("G", 1:6)
tissues <- c("Liver", "Kidney")
fc_rna <- data.frame(
  gene   = rep(genes, times = 2),
  tissue = factor(rep(tissues, each = 6), levels = tissues),
  log2fc = c(2.4, -1.8, 3.1, -2.6, 1.2, -0.9,
             1.9,  2.2, -2.8,  0.8, -1.5,  2.7)
)
fc_prot <- data.frame(
  gene   = rep(genes, times = 2),
  tissue = factor(rep(tissues, each = 6), levels = tissues),
  log2fc = c(2.0, -2.2, 2.4, -1.9, 1.6, -1.4,
             1.4,  2.6, -2.1,  1.3, -1.1,  3.0)
)

## links = NULL: the nodes that share a label are linked
f1 <- ggplot(fc_rna, aes(log2fc, factor(gene, levels = rev(genes)))) +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_point(aes(size = abs(log2fc), colour = log2fc > 0)) +
  facet_wrap(~tissue, ncol = 1) +
  labs(x = "log2 fold change (RNA-seq)", y = NULL) +
  theme_bw()

f2 <- ggplot(fc_prot, aes(log2fc, factor(gene, levels = rev(genes)))) +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_col(aes(fill = log2fc > 0), width = 0.6) +
  facet_wrap(~tissue, ncol = 1) +
  labs(x = "log2 fold change (proteomics)", y = NULL) +
  theme_bw()

plotlink(f1, f2, curvature = 0.4, gap = unit(2, "cm"))
```

How the facets are paired:

* the facets are counted **along the linked axis** — the panel rows for
  `axis = "y"`, the panel columns for `axis = "x"` — so a faceted plot is
  expected to be split along that axis (`facet_wrap(~grp, ncol = 1)` or
  `facet_grid(grp ~ .)` for a y link, `nrow = 1` or `. ~ grp` for an x link);
* when one plot has fewer facets than the other, its last facet is reused, and a
  plot without facets is linked to every facet of the other one;
* with `scales = "free"` a label may be missing from a facet; such a link is
  skipped and a message reports how many were dropped;
* both `facet_wrap()` and `facet_grid()` work, with or without a strip, and the
  two panels keep the same size.

## Unique nodes, both directions and self links

When the two plots share no label on the linked axis, use `link_y_unique()`
(or `link_x_unique()` for the stacked layout). The side of each end is then
read from the label itself, so:

* a link runs **from `from` to `to`** in whatever direction that implies —
  left to right, right to left, top to bottom or bottom to top — and the arrow
  head lands on the `to` node (`arrow_ends = "to"`, the default);
* `arrow_ends = "none"`, `"from"` and `"both"` are available too, and the head
  keeps following the direction of the link rather than its position on screen;
* one node can fan out to several nodes;
* `from` and `to` may name the **same** node, which is drawn as a small loop
  leaving the node and coming back to it, with the arrow head on the returning
  stroke (`loop_size` sets the radius of the loop).

![](man/figures/example-unique.png)

```r
## p1 and p2 do not share a single label on the linked axis
genes2 <- data.frame(
  gene       = paste0("gene", 5:1),
  enrichment = c(0.28, 0.65, 0.42, 0.92, 0.18)
)
proteins2 <- data.frame(
  protein = c("protein ff", "protein e", "protein d",
              "protein c", "protein bbb", "protein a"),
  count   = c(11, 12, 11, 12, 11, 10)
)

r1 <- ggplot(genes2, aes(enrichment, factor(gene, levels = gene))) +
  geom_point(aes(size = enrichment), colour = "grey25") +
  scale_size_continuous(range = c(0.5, 7), guide = "none") +
  labs(x = "Enrichment", y = NULL) +
  theme_bw()

r2 <- ggplot(proteins2, aes(count, factor(protein, levels = rev(protein)))) +
  geom_col(fill = "grey70", width = 0.85) +
  labs(x = "Count", y = NULL) +
  theme_bw()

link_y_unique(
  r1, r2,
  links = link_table(
    from = c("gene5", "gene5", "gene5", "protein d", "gene3", "gene2", "gene1"),
    to   = c("protein ff", "protein e", "protein d", "gene4",
             "protein c", "gene2", "protein a"),
    flow = c("up", "up", "up", "down", "down", "own", "up")
  ),
  colour = flow,
  colour_scale = c(up = "#F8766D", down = "#00BFC4", own = "#E64B35"),
  linewidth = 1.1,
  curvature = 0.5,
  gap = unit(2.4, "cm"),
  loop_size = unit(2.6, "mm")
)
```

In the figure `gene5` fans out to three proteins, `protein d` points back to
`gene4` (the arrow lands on `gene4`, the `to` node), and `gene2` is linked to
itself through the small loop attached to its label.

Labels that appear in both plots are ambiguous for these two functions and are
rejected with an explanatory error — use `link_y()` / `link_x()` for those.

## The relation table

`link_table()` builds the `from`/`to` table and recycles (or expands) any extra
argument into a column, so that a property can vary from link to link:

```r
link_table(
  from = c("gene1", "gene2"),
  to   = c("protein a", "protein b"),
  group = c("up", "down"),
  weight = c(0.8, 1.6)
)
```

With `link_y()` / `link_x()`, `from` values must exist on the linked axis of
`p1` and `to` values on the linked axis of `p2`; unknown values are reported
with the list of labels that are available. When `links` is omitted, nodes that
share the same label are linked. With the `-unique` variants each value may
belong to either plot, and `links` is required.

## Controlling the look of a link

Each argument below accepts **a constant** (`colour = "grey40"`), **the bare
name of a column of `links`** (`colour = regulation`), or **an expression of
those columns** (`linewidth = strength * 0.9`, `alpha = 0.3 + 0.7 * weight`),
which is evaluated the way an aesthetic is evaluated by `ggplot2`. Arguments
left at `NULL` use a column with the same name if it exists, otherwise the
default.

| argument | controls | default |
|---|---|---|
| `colour` | line colour; `colour_scale` translates categorical groups | `"grey30"` |
| `linewidth` | line width in mm (ggplot2 semantics) | `0.6` |
| `linetype` | grid/ggplot2 line type (`"solid"`, `"dashed"`, `2`, …) | `"solid"` |
| `alpha` | transparency, 0–1 | `1` |
| `arrow_size` | arrow head length in mm | `2.5` |
| `curvature` | share of the horizontal distance used by the Bezier handles: `0` = straight, `0.5` = Sankey-like S-curve | `0` |
| `arrow_ends` | `"to"`, `"from"`, `"both"`, `"none"` (relative to `from` → `to`) | `"to"` |
| `arrow_type` | `"closed"` (filled triangle, the usual style) or `"open"` head | `"closed"` |
| `loop_size` | radius of the loop of a self link (constant, in mm) | `2.5` |

Mapped aesthetics do not add a legend; pass `colour_scale` to keep the link
colours in sync with the colours used inside the plots.

## Where do the links start and end?

They span the corridor between the two facing label columns:

* a link **starts** just after the end of the longest label of `p1` on the
  facing side,
* a link **ends** just before the first character of the longest label of `p2`.

Positions are resolved when the figure is drawn, from the real geometry of the
patchwork layout and from the breaks of each plot's own scale, so the links
stay aligned with the categories at any output size or aspect ratio. A link
never covers an axis label, and a self link grows out of the node into the
corridor.

## Categorical axes only

A link between two continuous scales has no meaning, so numeric axes are
rejected:

```r
link_y(ggplot(mtcars, aes(wt, mpg)) + geom_point(),
       ggplot(mtcars, aes(hp, disp)) + geom_point())
#> Error: `plotlink()` links categorical axes only, but the y axis of `p1` is
#> continuous. Convert the mapped variable to a factor, e.g. `aes(y = factor(y))`.
```

## Details and limitations

* Faceted plots are linked facet by facet; facets are counted along the linked
  axis (panel rows for `axis = "y"`, panel columns for `axis = "x"`), so a
  faceted plot is expected to be split along that axis
  (`facet_wrap(~grp, ncol = 1)` or `facet_grid(grp ~ .)` for a y link,
  `nrow = 1` / `. ~ grp` for an x link).
* The legend of a plot can end up in the corridor (for instance a colour bar on
  the right of `p1`); `plotlink()` warns about it, and the legend can be moved
  with `theme(legend.position = ...)` or
  `patchwork::plot_layout(guides = "collect")`.
* Moving the axis of a plot to the facing side also moves its axis title there;
  `plotlink()` moves every y axis title back to the outer edge of the figure, so
  the corridor only contains the labels and the links.
* In the stacked layout an x axis title of `p1` would be crossed by the links;
  `plotlink()` warns and suggests
  `theme(axis.title.x = element_blank())`.
* `axis_position = "keep"` leaves the scales untouched; the links then start at
  the panel edge of the plot that does not show labels on the facing side.
* The returned object is a **gtable**, so it can be drawn with `print()`,
  `grid::grid.draw()`, `ggplot2::ggsave()` or `save_plotlink()`.

## Development

```r
devtools::load_all()   # load the package
devtools::test()       # run the test suite
devtools::check()      # run R CMD check
```

The figures in this README are produced by `data-raw/make-figures.R`.

## License

MIT © 2026 Baojin Zhou. The package lives at
<https://github.com/zhoubaojin/plotlink>; issues and pull requests are welcome.
