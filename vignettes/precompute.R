# The guides and the README need NOAA's websites, which R CMD check must not depend
# on. So they are run here, by hand, and the results are committed. After changing a
# .orig file or README.Rmd, or for new data, run from the package root, with the
# package installed:
#
#   Rscript vignettes/precompute.R
#
# Then read the results: text about the numbers may need changing too. The coast
# article sends about 900 requests, two seconds apart, unless they are saved.

knit <- function(folder, guide) {
  old <- setwd(folder)
  on.exit(setwd(old))
  knitr::knit(paste0(guide, ".Rmd.orig"), paste0(guide, ".Rmd"), quiet = TRUE,
              envir = new.env(parent = globalenv()))
}
rmarkdown::render("README.Rmd", quiet = TRUE)
unlink("README.html")
options(width = 80)  # the README's is 100
knit("vignettes", "tides")
knit("vignettes/articles", "coast")
