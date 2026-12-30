## Build the figures used in README.md.
## Run from the package root: Rscript data-raw/make-figures.R
suppressPackageStartupMessages({
  devtools::load_all(".", quiet = TRUE)
  library(ggplot2)
})

fig_dir <- "man/figures"
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

## ---- example 1: link the y axes (p1 + p2) --------------------------------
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
  theme_bw(base_size = 12)

p2 <- ggplot(proteins, aes(count, factor(protein, levels = rev(protein)))) +
  geom_col(aes(fill = regulation), width = 0.85) +
  scale_fill_manual(values = c(up = "#F8766D", down = "#00BFC4"), guide = "none") +
  scale_x_continuous(limits = c(0, 12.5), expand = expansion(mult = c(0, 0.01))) +
  labs(x = "Count", y = NULL) +
  theme_bw(base_size = 12)

links <- link_table(
  from = c("gene6", "gene5", "gene4", "gene3", "gene2", "gene1"),
  to   = c("protein ff", "protein e", "protein d",
           "protein c", "protein bbb", "protein a"),
  regulation = c("up", "down", "up", "down", "up", "down")
)

p_y <- link_y(
  p1, p2,
  links = links,
  colour = regulation,
  colour_scale = c(up = "#F8766D", down = "#00BFC4"),
  linewidth = 1.1,
  alpha = 0.75,
  arrow_size = 3,
  curvature = 0.5,
  gap = unit(2.2, "cm")
)
save_plotlink(p_y, file.path(fig_dir, "example-y.png"), width = 9.5, height = 4.8)

## ---- example 2: link the x axes (p1 / p2) --------------------------------
q1 <- ggplot(mtcars, aes(factor(cyl), mpg)) +
  geom_col(fill = "grey40", width = 0.7) +
  labs(x = NULL, y = "Miles per gallon") +
  theme_bw(base_size = 12)

q2 <- ggplot(mtcars, aes(factor(cyl), hp)) +
  geom_col(fill = "tomato", width = 0.7) +
  labs(x = "Number of cylinders", y = "Horsepower") +
  theme_bw(base_size = 12) +
  theme(axis.title.x = element_blank())

p_x <- link_x(
  q1, q2,
  links = link_table(from = c("4", "6", "8"), to = c("4", "6", "8"),
                     weight = c(0.8, 1.4, 2.0)),
  linewidth = weight,
  colour = "steelblue",
  arrow_size = 2.8,
  gap = unit(1.5, "cm")
)
save_plotlink(p_x, file.path(fig_dir, "example-x.png"), width = 5.5, height = 6.2)

## ---- example 3: unique nodes, both directions and a self link ------------
genes2 <- data.frame(
  gene = paste0("gene", 5:1),
  enrichment = c(0.28, 0.65, 0.42, 0.92, 0.18)
)
proteins2 <- data.frame(
  protein = c("protein ff", "protein e", "protein d",
              "protein c", "protein bbb", "protein a"),
  count = c(11, 12, 11, 12, 11, 10)
)

r1 <- ggplot(genes2, aes(enrichment, factor(gene, levels = gene))) +
  geom_point(aes(size = enrichment), colour = "grey25") +
  scale_size_continuous(range = c(0.5, 7), guide = "none") +
  labs(x = "Enrichment", y = NULL) +
  theme_bw(base_size = 12)

r2 <- ggplot(proteins2, aes(count, factor(protein, levels = rev(protein)))) +
  geom_col(fill = "grey70", width = 0.85) +
  scale_x_continuous(limits = c(0, 12.5), expand = expansion(mult = c(0, 0.01))) +
  labs(x = "Count", y = NULL) +
  theme_bw(base_size = 12)

links_u <- link_table(
  from = c("gene5", "gene5", "gene5", "protein d", "gene3", "gene2", "gene1"),
  to   = c("protein ff", "protein e", "protein d", "gene4",
           "protein c", "gene2", "protein a"),
  flow = c("up", "up", "up", "down", "down", "own", "up")
)

p_u <- link_y_unique(
  r1, r2,
  links = links_u,
  colour = flow,
  colour_scale = c(up = "#F8766D", down = "#00BFC4", own = "#E64B35"),
  linewidth = 1.1,
  alpha = 0.85,
  arrow_size = 2.8,
  curvature = 0.5,
  gap = unit(2.4, "cm"),
  loop_size = unit(3.4, "mm")
)
save_plotlink(p_u, file.path(fig_dir, "example-unique.png"), width = 9.5, height = 5.4)

## ---- example 4: two heatmaps, genes in transcriptome vs proteome ---------
genes_h <- paste0("G", sprintf("%02d", 1:10))
## log2 fold change (treated vs control) of the same genes in the two data
## sets: the last three genes change in opposite directions.
fc_rna <- c(-2.1, -1.6, 1.4, 2.3, -2.6, 1.8, 2.0, -1.9, 1.5, -1.2)
fc_prot <- c(-2.1, -1.6, 1.4, 2.3, -2.6, 1.8, 2.0, 1.9, -1.5, 1.2)

tile_data <- function(fc, samples) {
  data.frame(
    gene = rep(genes_h, times = length(samples)),
    sample = factor(rep(samples, each = length(genes_h)), levels = samples),
    z = as.vector(outer(fc, c(-0.6, -0.6, 0.6, 0.6), "*"))
  )
}

heat <- function(d, xlab, legend = "none") {
  ggplot(d, aes(sample, factor(gene, levels = rev(genes_h)), fill = z)) +
    geom_tile(colour = "white", linewidth = 0.5) +
    scale_fill_gradient2(low = "#2166AC", mid = "white", high = "#B2182B",
                         limits = c(-2, 2), guide = legend) +
    scale_x_discrete(expand = c(0, 0)) +
    scale_y_discrete(expand = c(0, 0)) +
    labs(x = xlab, y = NULL) +
    theme_bw(base_size = 11) +
    theme(panel.grid = element_blank(),
          legend.position = if (legend == "none") "none" else "left")
}

h1 <- heat(tile_data(fc_rna, c("ctrl1", "ctrl2", "trt1", "trt2")), "RNA-seq",
           legend = "colourbar")
h2 <- heat(tile_data(fc_prot, c("ctrl1", "ctrl2", "trt1", "trt2")), "Proteomics")

links_h <- link_table(
  from = genes_h,
  to = genes_h,
  relation = ifelse(sign(fc_rna) == sign(fc_prot),
                    "same direction", "opposite"),
  weight = pmin(abs(fc_rna), abs(fc_prot))
)

p_h <- link_y(
  h1, h2,
  links = links_h,
  colour = relation,
  colour_scale = c("same direction" = "#457B9D", "opposite" = "#E63946"),
  linewidth = weight * 0.9,
  alpha = 0.9,
  arrow_size = 2.4,
  gap = unit(2.2, "cm")
)
save_plotlink(p_h, file.path(fig_dir, "example-heatmap.png"),
              width = 9.5, height = 5.2)

## ---- example 4b: heat maps when the proteome is incomplete ---------------
## Eight genes in the transcriptome, five of them detected in the proteome. A
## gene that was never detected has no row in the second panel and stays
## unlinked: absence of evidence is not a disagreement.
genes_m   <- paste0("G", sprintf("%02d", 1:8))
fc_rna_m  <- c(2.6, -2.2, 1.9, -1.4, 2.9, -2.5, 1.1, -0.8)
fc_prot_m <- c(2.4, -2.0, 1.6,   NA, 2.7,   NA, -1.1,  NA)   # NA: not detected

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
    ## drop = FALSE keeps the three undetected rows, so that the rows of the two
    ## panels stay in step and the links stay horizontal
    scale_y_discrete(expand = c(0, 0), drop = FALSE) +
    labs(x = xlab, y = NULL) +
    theme_bw(base_size = 11) +
    theme(panel.grid = element_blank(),
          legend.position = if (legend == "none") "none" else "left",
          legend.key.height = unit(0.9, "cm"))
}

m1 <- heat_m(tiles_of(fc_rna_m,
                      c("ctrl1", "ctrl2", "ctrl3", "trt1", "trt2", "trt3")),
             "RNA-seq (8 genes)", legend = "colourbar")
m2 <- heat_m(tiles_of(fc_prot_m, c("ctrl1", "ctrl2", "trt1", "trt2")),
             "Proteomics (5 detected)")

## only a detected gene can be linked
detected_m <- genes_m[!is.na(fc_prot_m)]
i_m <- match(detected_m, genes_m)

links_hm <- link_table(
  from     = detected_m,
  to       = detected_m,
  relation = ifelse(sign(fc_rna_m[i_m]) == sign(fc_prot_m[i_m]),
                    "same direction", "opposite"),
  strength = pmin(abs(fc_rna_m[i_m]), abs(fc_prot_m[i_m]))
)

p_hm <- link_y(
  m1, m2,
  links = links_hm,
  colour = relation,
  colour_scale = c("same direction" = "#457B9D", "opposite" = "#E63946"),
  linewidth = strength * 0.9,
  alpha = 0.9,
  curvature = 0,               # straight: the two rows are the same gene
  arrow_size = 2.4,
  gap = unit(2.2, "cm")
)
save_plotlink(p_hm, file.path(fig_dir, "example-heatmap-missing.png"),
              width = 9.6, height = 4.8)

## ---- example 5: shared and panel-specific KEGG terms of two contrasts -----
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

bars <- function(d, contrast, mirror = FALSE) {
  ## most significant term at the top
  d$term <- factor(d$term, levels = rev(d$term))
  g <- ggplot(d, aes(logp, term)) +
    geom_col(fill = "#5B8FA8", width = 0.72) +
    labs(title = contrast, x = expression(-log[10]~italic(p)), y = NULL) +
    theme_bw(base_size = 11) +
    theme(panel.grid.minor = element_blank(),
          ## titles sit on the outer edge of each panel
          plot.title = element_text(size = 10, face = "plain",
                                    hjust = if (mirror) 1 else 0))
  if (mirror) {
    ## axis from high to low, so the bars grow leftwards towards the corridor
    g + geom_text(aes(label = sprintf("%.1f", logp)), hjust = 1.2, size = 3) +
      scale_x_reverse(limits = c(15, 0), breaks = c(0, 5, 10, 15),
                      expand = expansion(mult = c(0.01, 0)))
  } else {
    g + geom_text(aes(label = sprintf("%.1f", logp)), hjust = -0.2, size = 3) +
      scale_x_continuous(limits = c(0, 15), breaks = c(0, 5, 10, 15),
                         expand = expansion(mult = c(0, 0.01)))
  }
}

## the two panels are mirrored: both start at 0 next to the corridor
k1 <- bars(kegg1, "drug1 vs control", mirror = TRUE)
k2 <- bars(kegg2, "drug2 vs control")

shared_kegg <- intersect(kegg1$term, kegg2$term)

p_k <- link_y(
  k1, k2,
  links = link_table(from = shared_kegg, to = shared_kegg),
  colour = "grey35",
  linewidth = 0.9,
  alpha = 0.9,
  arrow_ends = "none",          # the terms are shared, no direction implied
  curvature = 0.5,
  gap = unit(2.4, "cm")
)
save_plotlink(p_k, file.path(fig_dir, "example-kegg.png"),
              width = 9.6, height = 5.0)

## ---- example 5b: the same two contrasts as dot plots ---------------------
## (term names shortened here; use the full KEGG names in your own figure)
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
    scale_colour_gradient(low = "#F4A582", high = "#B2182B",
                          limits = c(0, 13),
                          name = expression(-log[10]~italic(p))) +
    labs(title = contrast, x = expression(-log[10]~italic(p)), y = NULL) +
    theme_bw(base_size = 11) +
    theme(panel.grid.minor = element_blank(),
          legend.position = legend,
          legend.key.height = unit(0.55, "cm"),
          plot.title = element_text(size = 10, face = "plain",
                                    hjust = if (mirror) 1 else 0))
  if (mirror) {
    g + scale_x_reverse(limits = c(14, 0), breaks = c(0, 5, 10))
  } else {
    g + scale_x_continuous(limits = c(0, 14), breaks = c(0, 5, 10))
  }
}

d1 <- dots(kegg1_d, "drug1 vs control", mirror = TRUE)   # zero at the inner edge
d2 <- dots(kegg2_d, "drug2 vs control", legend = "none")

## merge() does the bookkeeping when the two term tables come from
## clusterProfiler etc.: it keeps the shared terms and pairs the statistics
both_kegg <- merge(kegg1_d[, c("term", "logp")], kegg2_d[, c("term", "logp")],
                   by = "term", suffixes = c("_1", "_2"))

links_kd <- link_table(
  from     = both_kegg$term,
  to       = both_kegg$term,
  stronger = ifelse(both_kegg$logp_1 >= both_kegg$logp_2,
                    "more significant in drug1", "more significant in drug2"),
  delta    = abs(both_kegg$logp_1 - both_kegg$logp_2)
)

p_kd <- link_y(
  d1, d2,
  links = links_kd,
  colour = stronger,
  colour_scale = c("more significant in drug1" = "#7570B3",
                   "more significant in drug2" = "#1B9E77"),
  linewidth = 0.6 + delta * 0.22,
  alpha = 0.9,
  arrow_ends = "none",
  curvature = 0.5,
  gap = unit(2.4, "cm")
)
save_plotlink(p_kd, file.path(fig_dir, "example-kegg-dot.png"),
              width = 9.8, height = 4.8)

## ---- example 6: faceted plots, linked facet by facet ---------------------
## The same six genes measured in two tissues: every facet of the left plot is
## linked with the matching facet of the right plot.
tissues <- c("Liver", "Kidney")
genes_f <- paste0("G", 1:6)
fc_rna_f <- data.frame(
  gene = rep(genes_f, times = 2),
  tissue = factor(rep(tissues, each = 6), levels = tissues),
  log2fc = c(2.4, -1.8, 3.1, -2.6, 1.2, -0.9,
             1.9, 2.2, -2.8, 0.8, -1.5, 2.7)
)
fc_prot_f <- data.frame(
  gene = rep(genes_f, times = 2),
  tissue = factor(rep(tissues, each = 6), levels = tissues),
  log2fc = c(2.0, -2.2, 2.4, -1.9, 1.6, -1.4,
             1.4, 2.6, -2.1, 1.3, -1.1, 3.0)
)

f1 <- ggplot(fc_rna_f, aes(log2fc, factor(gene, levels = rev(genes_f)))) +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_point(aes(size = abs(log2fc), colour = log2fc > 0)) +
  scale_size_continuous(range = c(0.6, 6), guide = "none") +
  scale_colour_manual(values = c(`TRUE` = "#B2182B", `FALSE` = "#2166AC"),
                      guide = "none") +
  scale_x_continuous(limits = c(-3.4, 3.4)) +
  facet_wrap(~tissue, ncol = 1) +
  labs(x = "log2 fold change (RNA-seq)", y = NULL) +
  theme_bw(base_size = 11) +
  theme(panel.grid.minor = element_blank())

f2 <- ggplot(fc_prot_f, aes(log2fc, factor(gene, levels = rev(genes_f)))) +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_col(aes(fill = log2fc > 0), width = 0.6) +
  scale_fill_manual(values = c(`TRUE` = "#B2182B", `FALSE` = "#2166AC"),
                    guide = "none") +
  scale_x_continuous(limits = c(-3.4, 3.4)) +
  facet_wrap(~tissue, ncol = 1) +
  labs(x = "log2 fold change (proteomics)", y = NULL) +
  theme_bw(base_size = 11) +
  theme(panel.grid.minor = element_blank())

p_f <- plotlink(f1, f2, curvature = 0.4, arrow_size = 2.4,
                colour = "grey35", linewidth = 0.9, gap = unit(2.0, "cm"))
save_plotlink(p_f, file.path(fig_dir, "example-facet.png"),
              width = 9.0, height = 6.0)

message("figures written to ", fig_dir)

