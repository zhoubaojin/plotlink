# The from/to relation table and the resolution of the per-link aesthetics.

#' Build a `from`/`to` relation table
#'
#' Creates the two-column table that describes which node of the first plot
#' (`from`) is connected to which node of the second plot (`to`). Extra
#' arguments are recycled (or expanded) to the number of links and become
#' columns of the table, so that every graphical property of a link can be
#' controlled by a variable, exactly like an aesthetic of `geom_line()`.
#'
#' @param from,to Character vectors of node labels. The labels must exist on
#'   the linked axis of the first (`from`) and second (`to`) plot. Different
#'   lengths are combined as all pairs (see [base::expand.grid()]).
#' @param ... Optional columns added to the table, for example
#'   `colour = "steelblue"`. They are recycled to the number of links.
#'
#' @return A data frame with at least the columns `from` and `to`.
#'
#' @examples
#' link_table(
#'   from = c("gene1", "gene2"),
#'   to   = c("protein a", "protein b"),
#'   colour = c("red", "blue"),
#'   linewidth = 1.2
#' )
#' @export
link_table <- function(from, to, ...) {
  from <- as.character(from)
  to <- as.character(to)
  n <- max(length(from), length(to))
  if (n == 0L) {
    stop("`from` and `to` must not be empty.", call. = FALSE)
  }
  out <- data.frame(
    from = rep_len(from, n),
    to = rep_len(to, n),
    stringsAsFactors = FALSE
  )
  extra <- list(...)
  if (length(extra)) {
    if (is.null(names(extra)) || any(names(extra) == "")) {
      stop("All extra arguments of `link_table()` must be named.", call. = FALSE)
    }
    for (nm in names(extra)) {
      value <- extra[[nm]]
      if (length(value) != 1L && length(value) != n) {
        stop(
          sprintf(
            "Column `%s` has length %d; it must have length 1 or %d.",
            nm, length(value), n
          ),
          call. = FALSE
        )
      }
      out[[nm]] <- rep_len(value, n)
    }
  }
  out
}

# Default relation table: identical labels are linked.
default_links <- function(labels1, labels2) {
  shared <- intersect(labels1, labels2)
  if (!length(shared)) {
    stop(
      paste0(
        "`links` is missing and the two axes have no label in common, so no ",
        "default relation can be guessed.\n",
        "  Labels of `p1`: ", fmt_values(labels1), "\n",
        "  Labels of `p2`: ", fmt_values(labels2), "\n",
        "  Supply the relation explicitly, e.g. ",
        '`links = link_table(from = ..., to = ...)`.'
      ),
      call. = FALSE
    )
  }
  data.frame(from = shared, to = shared, stringsAsFactors = FALSE)
}

validate_links <- function(links, labels1, labels2) {
  if (is.null(links)) {
    return(default_links(labels1, labels2))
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

  bad_from <- setdiff(unique(links$from), labels1)
  if (length(bad_from)) {
    stop(
      sprintf(
        "Unknown `from` node(s): %s.\n  Labels available on the linked axis of `p1`: %s",
        fmt_values(bad_from), fmt_values(labels1)
      ),
      call. = FALSE
    )
  }
  bad_to <- setdiff(unique(links$to), labels2)
  if (length(bad_to)) {
    stop(
      sprintf(
        "Unknown `to` node(s): %s.\n  Labels available on the linked axis of `p2`: %s",
        fmt_values(bad_to), fmt_values(labels2)
      ),
      call. = FALSE
    )
  }
  links
}

# Resolve one graphical property of the links.
#
# `quo` is the unevaluated user argument. A bare name that matches a column of
# `links` is *mapped* (the column values are used, so the property varies from
# link to link); anything else is evaluated and used as a constant. When the
# argument is left at `NULL`, a column with the same name is used if it
# exists, otherwise `default` is returned.
resolve_property <- function(quo, links, name, default, arg) {
  expr <- rlang::get_expr(quo)

  if (rlang::is_symbol(expr)) {
    col <- rlang::as_name(expr)
    if (col %in% names(links)) {
      value <- links[[col]]
      if (length(value) != nrow(links)) {
        stop(
          sprintf(
            "Column `%s` of `links` must have one value per link (%d).",
            col, nrow(links)
          ),
          call. = FALSE
        )
      }
      return(value)
    }
    # A bare name that is not a column: evaluate it in the caller's environment
    # (e.g. `colour = my_colour` where `my_colour <- "red"`).
  }

  # An expression made of columns of `links` (e.g. `linewidth = weight * 0.9`)
  # is evaluated in a data mask, the way an aesthetic is evaluated by ggplot2;
  # if that fails, it is evaluated in the caller's environment instead, so that
  # `colour = my_colour` works with a variable of the calling scope.
  value <- tryCatch(
    rlang::eval_tidy(quo, data = links),
    error = function(e) {
      tryCatch(
        rlang::eval_tidy(quo),
        error = function(e2) {
          stop(
            sprintf(
              "Can't evaluate `%s`: %s\n  Use a column of `links`, an expression of those columns, a constant, or a variable from the calling environment.",
              arg, conditionMessage(e2)
            ),
            call. = FALSE
          )
        }
      )
    }
  )

  if (is.null(value)) {
    # Not supplied: fall back to a same-named column, then to the default.
    if (name %in% names(links)) {
      return(rep_len(links[[name]], nrow(links)))
    }
    return(rep_len(default, nrow(links)))
  }

  if (length(value) == 1L) {
    return(rep_len(value, nrow(links)))
  }
  if (length(value) != nrow(links)) {
    stop(
      sprintf(
        "`%s` must be length 1 or %d (one value per link), not %d.",
        arg, nrow(links), length(value)
      ),
      call. = FALSE
    )
  }
  value
}

# Turn the resolved `colour` values into colours understood by grid.
#
# Colour names and hex values are used as they are. When the values are
# categories instead of colours (for example `colour = regulation`), they are
# translated with `colour_scale` when one is given, and otherwise with the
# default discrete palette of ggplot2 (an HCL hue wheel), so that mapping a
# variable behaves like `aes(colour = ...)` does in ggplot2.
normalize_colour <- function(x, colour_scale = NULL) {
  if (is.numeric(x)) {
    return(x)
  }
  x_chr <- as.character(x)
  if (!length(x_chr)) {
    return(x_chr)
  }
  is_colour <- tryCatch(
    {
      grDevices::col2rgb(x_chr[!is.na(x_chr)])
      TRUE
    },
    error = function(e) FALSE
  )
  if (is_colour) {
    return(x_chr)
  }

  levels <- unique(x_chr[!is.na(x_chr)])
  if (!is.null(colour_scale)) {
    if (is.function(colour_scale)) {
      cols <- colour_scale(levels)
    } else {
      if (is.null(names(colour_scale))) {
        stop(
          "`colour_scale` must be a named vector of colours (or a function).",
          call. = FALSE
        )
      }
      unknown <- setdiff(levels, names(colour_scale))
      if (length(unknown)) {
        stop(
          sprintf(
            "`colour_scale` has no colour for: %s.",
            fmt_values(unknown)
          ),
          call. = FALSE
        )
      }
      cols <- unname(colour_scale[levels])
    }
    if (length(cols) != length(levels)) {
      stop(
        "`colour_scale` must return one colour per group.",
        call. = FALSE
      )
    }
  } else {
    n <- length(levels)
    cols <- grDevices::hcl(
      h = seq(15, 375, length.out = n + 1L)[seq_len(n)],
      c = 100, l = 65
    )
  }

  out <- cols[match(x_chr, levels)]
  out[is.na(x_chr)] <- NA
  out
}
