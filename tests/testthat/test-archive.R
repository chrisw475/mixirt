# Regression against the replication archive of Fowler et al. (2023).
#
# The internal data frame mixirt:::cces2010_reference holds the archive's
# round-1 estimates (x, w1, w2, w3) for the 1,300 respondents of the 2010
# CCES module. A shortened fit (15 EM iterations, 500 ideal-point draws)
# takes about a minute and should already reproduce the archive closely; the
# full fit (30 iterations, 1,000 draws) matches even more tightly.

test_that("mix_irt reproduces the archive estimates on the 2010 CCES module", {
  skip_on_cran()

  ref <- mixirt:::cces2010_reference
  expect_s3_class(ref, "data.frame")
  expect_true(all(c("respondent", "x", "w1", "w2", "w3") %in% names(ref)))

  items <- cces2010_module[, -(1:2)]
  expect_identical(dim(items), c(1300L, 133L))

  fit <- mix_irt(items, max_iter = 15, n_draws = 500, seed = 1,
                 anchor = cces2010_module$pid3)

  # Every respondent answered at least one item, so none were dropped.
  expect_true(all(fit$kept_rows))
  expect_equal(fit$n, 1300)
  expect_equal(fit$k, 133)
  expect_identical(fit$dropped_items, character(0))

  # Align the archive estimates with the fit by respondent id.
  idx <- match(cces2010_module$respondent, ref$respondent)
  expect_false(anyNA(idx))
  ref <- ref[idx, ]

  # Ideal points: same scale and orientation as the archive after anchoring
  # on party identification.
  rho <- stats::cor(fit$x, ref$x)
  expect_gt(rho, 0.99)

  # Modal classification agrees with the archive's round-1 classification.
  ref_type <- c("Downsian", "Conversian", "Inattentive")[
    max.col(as.matrix(ref[, c("w1", "w2", "w3")]), ties.method = "first")]
  agreement <- mean(as.character(classify(fit)) == ref_type)
  expect_gt(agreement, 0.97)

  # Type shares close to the archive's .771 / .220 / .009.
  expect_equal(unname(fit$p), c(0.771, 0.220, 0.009), tolerance = 0.02)
})
