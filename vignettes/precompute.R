# Pre-render vignettes that depend on NOAA API access.
#
# Run from the package root:
#   Rscript vignettes/precompute.R
#
# This knits each .Rmd.orig into the .Rmd that ships with the package.
# Figures are saved to vignettes/figures/ and committed alongside the .Rmd.

library(knitr)

dir.create("vignettes/figures", showWarnings = FALSE)

orig_files <- list.files("vignettes", pattern = "\\.Rmd\\.orig$",
                         full.names = TRUE)

for (orig in orig_files) {
  out <- sub("\\.orig$", "", orig)
  message("Rendering ", basename(orig), " -> ", basename(out))
  knit(orig, output = out)
}

message("Done. Commit the .Rmd files and vignettes/figures/ directory.")
