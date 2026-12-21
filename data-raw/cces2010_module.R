## Build the `cces2010_module` data set and the internal reference estimates.
##
## Source files live in the reply-paper replication archive:
##   module2010_plus_estimates.dta  -- 1,300 respondents to the 2010 CCES
##                                     module, 133 binary policy items, plus
##                                     the round-1 mixture estimates
##   two_conversians_est.RData      -- adds the second-Conversian-round
##                                     estimates (w1_2, w2_2, w3_2)
##
## The archive is not part of the package. By default this script looks for
## it next to the package, in "../Reply Analysis/replication archive" (its
## place in the authors' shared folder). To use another copy, set the
## environment variable MIXIRT_ARCHIVE to its path before running.
##
## Run from the package root with:  source("data-raw/cces2010_module.R")

library(haven)

archive <- Sys.getenv("MIXIRT_ARCHIVE", file.path("..", "Reply Analysis", "replication archive"))
archive <- normalizePath(archive, mustWork = TRUE)
raw <- haven::read_dta(file.path(archive, "module2010_plus_estimates.dta"))

# The policy items occupy two blocks of columns in the archive files; keep
# the blocks and drop any item nobody in this module answered. This is the
# same selection used by step1_est_2conversians.R in the archive.
nm <- names(raw)
block1 <- seq(which(nm == "cces2006_climatechange"), which(nm == "cces2010_immigration1"))
block2 <- seq(which(nm == "naes2004_assaultweapons"), which(nm == "cces2016_kavanaugh"))
item_cols <- nm[unique(c(block1, block2))]   # the two blocks overlap; keep each column once
item_cols <- item_cols[colSums(!is.na(raw[item_cols])) > 0]
stopifnot(length(item_cols) == 133)

cces2010_module <- data.frame(
  # the row number, not the survey's respondent identifier: the package does
  # not redistribute the identifiers, so rows cannot be linked to other CCES
  # variables. Row order is the archive's, so estimates stay aligned.
  respondent = as.character(seq_len(nrow(raw))),
  # no survey weights exist for this module (the archive's weight variable is
  # missing for every respondent), so none is carried into the package
  pid3 = as.integer(raw$pid3),
  stringsAsFactors = FALSE
)
items <- as.data.frame(lapply(raw[item_cols], function(v) as.integer(zap_labels(v))))
stopifnot(all(unlist(items) %in% c(0L, 1L, NA)))
cces2010_module <- cbind(cces2010_module, items)
rownames(cces2010_module) <- NULL

usethis::use_data(cces2010_module, overwrite = TRUE, compress = "xz")

## Reference estimates from the archive, stored internally for regression
## tests: round-1 ideal points and type probabilities from the .dta, and the
## second-round probabilities from the RData file.
load(file.path(archive, "two_conversians_est.RData"))  # loads `df`
mod <- df[df$source == "CCES_2010_Module", ]
mod <- mod[match(as.character(raw$respondent), as.character(mod$respondent)), ]
stopifnot(!anyNA(mod$respondent))

cces2010_reference <- data.frame(
  respondent = cces2010_module$respondent,
  x = as.numeric(raw$x),
  w1 = as.numeric(raw$w1), w2 = as.numeric(raw$w2), w3 = as.numeric(raw$w3),
  w1_2 = as.numeric(mod$w1_2), w2_2 = as.numeric(mod$w2_2), w3_2 = as.numeric(mod$w3_2)
)
usethis::use_data(cces2010_reference, internal = TRUE, overwrite = TRUE)
