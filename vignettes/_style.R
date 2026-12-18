# Shared knitr setup and chart style for the readnoaa vignettes.
#
# Sourced from a hidden chunk at the top of each vignettes/*.Rmd.orig when
# it is precomputed (see vignettes/precompute.R). Needs ggplot2, ragg and
# the Lato font locally; readers of the knitted vignettes need none of them.

`%||%` <- function(a, b) if (is.null(a)) b else a

vignette_setup <- function(prefix) {
  knitr::opts_chunk$set(
    collapse = TRUE, comment = "#>", fig.width = 8, fig.height = 4.8,
    fig.align = "center", fig.path = paste0("figures/", prefix, "-"),
    dev = "ragg_png", dpi = 150, out.width = "100%",
    warning = FALSE, message = FALSE, error = FALSE
  )
  knitr::knit_hooks$set(plot = function(x, options) {
    sprintf('\n<img src="%s" alt="%s" width="100%%" />\n', x,
            htmltools::htmlEscape(options$fig.alt %||% "", attribute = TRUE))
  })
  options(readnoaa.quiet = TRUE)
}

ink    <- "#1d2733"
muted  <- "#6b7684"
grid_c <- "#e8ebef"
accent <- "#1f5c99"
warm   <- "#c4442f"
cool   <- "#3b7bbf"
sand   <- "#f4f1ea"

wrap  <- function(x, width = 96) paste(strwrap(x, width), collapse = "\n")
minus <- function(x) gsub("-", "−", x)
deg   <- function(x, d = 0) minus(paste0(formatC(x, format = "f", digits = d), "°C"))

theme_noaa <- function(base = 11) {
  ggplot2::theme_minimal(base_size = base, base_family = "Lato") +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", size = ggplot2::rel(1.4),
                                         colour = ink, margin = ggplot2::margin(b = 5)),
      plot.subtitle = ggplot2::element_text(colour = muted, lineheight = 1.2,
                                            margin = ggplot2::margin(b = 16)),
      plot.caption = ggplot2::element_text(colour = muted, size = ggplot2::rel(0.75),
                                           hjust = 0, margin = ggplot2::margin(t = 14)),
      plot.title.position = "plot",
      plot.caption.position = "plot",
      axis.text = ggplot2::element_text(colour = muted),
      axis.title = ggplot2::element_text(colour = muted, size = ggplot2::rel(0.85)),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.x = ggplot2::element_blank(),
      panel.grid.major.y = ggplot2::element_line(colour = grid_c, linewidth = 0.4),
      strip.text = ggplot2::element_text(face = "bold", colour = ink, hjust = 0,
                                         size = ggplot2::rel(1)),
      legend.position = "none",
      plot.background = ggplot2::element_rect(fill = "white", colour = NA),
      plot.margin = ggplot2::margin(18, 24, 14, 18)
    )
}
