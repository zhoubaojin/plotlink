library(ggplot2)

# A pair of small plots with a categorical y axis, used by the tests.
test_plots_y <- function() {
  list(
    p1 = ggplot2::ggplot(mtcars, ggplot2::aes(wt, factor(cyl))) +
      ggplot2::geom_point(),
    p2 = ggplot2::ggplot(mtcars, ggplot2::aes(hp, factor(cyl))) +
      ggplot2::geom_point()
  )
}

# A pair of small plots with a categorical x axis.
test_plots_x <- function() {
  list(
    p1 = ggplot2::ggplot(mtcars, ggplot2::aes(factor(cyl), mpg)) +
      ggplot2::geom_col() +
      ggplot2::theme(axis.title.x = ggplot2::element_blank()),
    p2 = ggplot2::ggplot(mtcars, ggplot2::aes(factor(cyl), hp)) +
      ggplot2::geom_col() +
      ggplot2::theme(axis.title.x = ggplot2::element_blank())
  )
}

# A pair of plots whose y labels are all different, for the "-unique" links.
test_plots_unique_y <- function() {
  genes <- data.frame(
    gene = c("gene1", "gene2", "gene3", "gene4"),
    enrichment = c(0.2, 0.5, 0.7, 0.9),
    stringsAsFactors = FALSE
  )
  proteins <- data.frame(
    protein = c("protein a", "protein b", "protein c"),
    count = c(3, 5, 7),
    stringsAsFactors = FALSE
  )
  list(
    p1 = ggplot2::ggplot(genes, ggplot2::aes(enrichment, gene)) +
      ggplot2::geom_point(),
    p2 = ggplot2::ggplot(proteins, ggplot2::aes(count, protein)) +
      ggplot2::geom_col()
  )
}

# A pair of plots whose x labels are all different, for the "-unique" links.
test_plots_unique_x <- function() {
  a <- data.frame(day = c("mon", "tue", "wed"), value = c(1, 2, 3))
  b <- data.frame(slot = c("am", "pm"), value = c(4, 5))
  list(
    p1 = ggplot2::ggplot(a, ggplot2::aes(day, value)) +
      ggplot2::geom_col() +
      ggplot2::theme(axis.title.x = ggplot2::element_blank()),
    p2 = ggplot2::ggplot(b, ggplot2::aes(slot, value)) +
      ggplot2::geom_col() +
      ggplot2::theme(axis.title.x = ggplot2::element_blank())
  )
}

# A pair of faceted plots with a categorical y axis: two panel rows, so two
# facet pairs are linked.
test_plots_facet_y <- function() {
  a <- data.frame(
    gene = factor(rep(c("g1", "g2", "g3"), 2), levels = c("g1", "g2", "g3")),
    grp = rep(c("A", "B"), each = 3),
    value = c(1, 2, 3, 4, 5, 6)
  )
  b <- data.frame(
    prot = factor(rep(c("p1", "p2", "p3"), 2), levels = c("p1", "p2", "p3")),
    grp = rep(c("B", "A"), each = 3),
    value = c(6, 5, 4, 3, 2, 1)
  )
  list(
    p1 = ggplot2::ggplot(a, ggplot2::aes(value, gene)) +
      ggplot2::geom_point() +
      ggplot2::facet_wrap(~grp, ncol = 1) +
      ggplot2::theme(axis.title.y = ggplot2::element_blank()),
    p2 = ggplot2::ggplot(b, ggplot2::aes(value, prot)) +
      ggplot2::geom_point() +
      ggplot2::facet_wrap(~grp, ncol = 1) +
      ggplot2::theme(axis.title.y = ggplot2::element_blank())
  )
}

# A pair of faceted plots with a categorical x axis: two panel columns.
test_plots_facet_x <- function() {
  a <- data.frame(
    gene = factor(rep(c("g1", "g2"), 2), levels = c("g1", "g2")),
    grp = rep(c("A", "B"), each = 2),
    value = c(1, 2, 3, 4)
  )
  b <- data.frame(
    prot = factor(rep(c("p1", "p2"), 2), levels = c("p1", "p2")),
    grp = rep(c("B", "A"), each = 2),
    value = c(4, 3, 2, 1)
  )
  list(
    p1 = ggplot2::ggplot(a, ggplot2::aes(gene, value)) +
      ggplot2::geom_col() +
      ggplot2::facet_wrap(~grp, nrow = 1) +
      ggplot2::theme(axis.title.x = ggplot2::element_blank()),
    p2 = ggplot2::ggplot(b, ggplot2::aes(prot, value)) +
      ggplot2::geom_col() +
      ggplot2::facet_wrap(~grp, nrow = 1) +
      ggplot2::theme(axis.title.x = ggplot2::element_blank())
  )
}
