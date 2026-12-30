# Internal helpers that read and modify the linked axis of a ggplot object.

# Format a value for an error message.
fmt_values <- function(x, max = 6L) {
  x <- as.character(x)
  if (length(x) > max) {
    x <- c(x[seq_len(max)], sprintf("... (%d more)", length(x) - max))
  }
  paste0('"', x, '"', collapse = ", ")
}

# Does a built ViewScale / scale object represent a categorical axis?
axis_is_discrete <- function(view_scale) {
  ok <- tryCatch(isTRUE(view_scale$is_discrete()), error = function(e) NULL)
  if (!is.null(ok)) {
    return(ok)
  }
  inherits(view_scale$scale, "ScaleDiscrete")
}

# Extract the category labels of a built axis and the position of each label
# inside the panel, expressed as a fraction of the panel extent (0 = lower or
# left edge of the panel, 1 = upper or right edge).
axis_categories <- function(view_scale, axis, arg, details) {
  brks <- view_scale$breaks
  pos <- attr(brks, "pos")

  if (is.null(pos)) {
    # ggplot2 (< 4.0) and continuous scales store break positions directly.
    labels <- tryCatch(view_scale$get_labels(), error = function(e) NULL)
    if (is.null(labels)) {
      labels <- brks
    }
    pos <- suppressWarnings(as.numeric(brks))
    if (anyNA(pos)) {
      pos <- seq_along(labels)
    }
  } else {
    labels <- brks
  }

  labels <- as.character(labels)
  rng <- view_scale$continuous_range
  if (is.null(rng) || length(rng) != 2L || !all(is.finite(rng)) || diff(rng) == 0) {
    stop(
      sprintf(
        "Could not determine the extent of the %s axis of `%s`.\n%s",
        axis, arg, details
      ),
      call. = FALSE
    )
  }

  list(
    labels = labels,
    npc = (pos - rng[1]) / diff(rng),
    range = rng
  )
}

# Read the linked axis of one plot.
#
# Returns the labels found on that axis (the union over the panels), the
# position of every label inside every panel, and a *built* copy of the plot
# (which owns a complete set of scales, so that the axis position can be changed
# without touching the user's object).
inspect_axis <- function(plot, axis, arg) {
  if (!inherits(plot, "ggplot")) {
    stop(
      sprintf(
        "`%s` must be a ggplot object, not an object of class <%s>.",
        arg, paste(class(plot), collapse = "/")
      ),
      call. = FALSE
    )
  }

  built <- ggplot2::ggplot_build(plot)
  panel_params <- built$layout$panel_params
  n_panels <- length(panel_params)
  if (!n_panels) {
    stop(
      sprintf("`%s` does not contain any panel to link.", arg),
      call. = FALSE
    )
  }

  details <- paste0(
    "  Convert the mapped variable to a factor, e.g. ",
    sprintf("`aes(%s = factor(%s))`.", axis, axis)
  )

  panels <- vector("list", n_panels)
  for (i in seq_len(n_panels)) {
    view_scale <- panel_params[[i]][[axis]]
    if (is.null(view_scale)) {
      stop(
        sprintf("`%s` has no %s axis to link.", arg, axis),
        call. = FALSE
      )
    }
    if (!axis_is_discrete(view_scale)) {
      stop(
        sprintf(
          paste0(
            "`plotlink()` links categorical axes only, but the %s axis of `%s` ",
            "is continuous.\n%s"
          ),
          axis, arg, details
        ),
        call. = FALSE
      )
    }
    panels[[i]] <- axis_categories(view_scale, axis, arg, details)
  }

  labels <- unique(unlist(lapply(panels, function(p) p$labels), use.names = FALSE))

  list(
    labels = labels,
    npc = panels[[1L]]$npc,
    panels = panels,
    n_panels = n_panels,
    layout = built$layout$layout,
    plot = built$plot
  )
}

# Move an axis of a *built* plot clone to the requested side.
#
# The scale objects of `built$plot` are private copies, so editing them in
# place neither invalidates the plot that is finally drawn nor the object the
# caller passed in.
relocate_axis <- function(built_plot, axis, position) {
  for (i in seq_along(built_plot$scales$scales)) {
    sc <- built_plot$scales$scales[[i]]
    if (axis %in% sc$aesthetics) {
      sc$position <- position
      built_plot$scales$scales[[i]] <- sc
    }
  }
  built_plot
}
