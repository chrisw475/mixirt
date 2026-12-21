## Precompute the slow results shown in vignettes/classifying-respondents.Rmd.
##
## The vignette fits the model to the 2010 CCES module several times: the
## main fit, the two-round fit, and three recovery checks. Together they
## take a few minutes, which is too slow to repeat every time the package
## is built or checked. This script runs them once and saves the results to
## inst/extdata/vignette_results.rds. The vignette displays the same code
## without running it, loads the saved results, and computes everything
## else (tables, plots, helper output) live.
##
## RERUN THIS SCRIPT whenever the model code changes. A test
## (tests/testthat/test-vignette_results.R) fails if the saved results no
## longer match what the current code produces on a small probe data set,
## and the vignette prints a note in the same situation.
##
## Run from the package root, with the current code loaded:
##   devtools::load_all(); source("data-raw/vignette_results.R")
## It takes about five minutes.

stopifnot("mixirt" %in% loadedNamespaces())
library(mixirt)

## the same item matrix the vignette builds
data(cces2010_module, package = "mixirt", envir = environment())
items <- as.matrix(cces2010_module[, setdiff(names(cces2010_module), c("respondent", "pid3"))])
rownames(items) <- cces2010_module$respondent

## --- the calls shown in the vignette, with the same arguments -------------
fit  <- mix_irt(items, seed = 2010, anchor = cces2010_module$pid3)
fit2 <- mix_irt_multi(items, n_conversian = 2, seed = 2010,
                      anchor = cces2010_module$pid3)
recovery        <- check_recovery(fit, items, seed = 1, max_iter = 15, n_draws = 500)
recovery_null   <- check_recovery(fit, items, scenario = "all_downsian", seed = 1,
                                  max_iter = 15, n_draws = 500)
recovery_second <- check_recovery(fit, items, n_conversian = 2, seed = 1,
                                  max_iter = 15, n_draws = 500)

## the checks carry their full refit, which the vignette never uses; drop it
## to keep the saved file small
recovery$refit <- recovery_null$refit <- recovery_second$refit <- NULL

## --- a fingerprint of the model code ---------------------------------------
## mixirt:::model_fingerprint() is a tiny seeded fit. If the estimation code
## changes in any way that changes results, the fingerprint changes too, and
## the saved results above are out of date.
vignette_results <- list(
  fit = fit, fit2 = fit2,
  recovery = recovery, recovery_null = recovery_null, recovery_second = recovery_second,
  probe = mixirt:::model_fingerprint(),
  version = as.character(utils::packageVersion("mixirt")),
  created = as.character(Sys.Date()),
  r_version = R.version.string
)
dir.create(file.path("inst", "extdata"), recursive = TRUE, showWarnings = FALSE)
saveRDS(vignette_results, file.path("inst", "extdata", "vignette_results.rds"), compress = "xz")
message("saved inst/extdata/vignette_results.rds (",
        round(file.size(file.path("inst", "extdata", "vignette_results.rds")) / 1024), " KB)")
