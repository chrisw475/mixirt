# The vignette loads its slow results (two fits and three recovery checks on
# the 2010 CCES module) from inst/extdata/vignette_results.rds instead of
# refitting the model on every build. These tests make sure that file is
# present, describes the bundled data, reproduces the archive, and was
# produced by the estimation code as it stands now. If the last test fails,
# the model code changed: rerun data-raw/vignette_results.R.

test_that("the saved vignette results are present and complete", {
  path <- system.file("extdata", "vignette_results.rds", package = "mixirt")
  expect_true(nzchar(path))
  saved <- readRDS(path)
  expect_named(saved, c("fit", "fit2", "recovery", "recovery_null", "recovery_second",
                        "probe", "version", "created", "r_version"))
  expect_s3_class(saved$fit, "mix_irt")
  expect_s3_class(saved$fit2, "mix_irt_multi")
  for (chk in c("recovery", "recovery_null", "recovery_second")) {
    expect_s3_class(saved[[chk]], "mix_irt_check")
    expect_null(saved[[chk]]$refit)                 # dropped to keep the file small
    expect_output(print(saved[[chk]]), "classified correctly")
  }
  # the saved fits describe the bundled module, respondent for respondent
  expect_identical(names(saved$fit$x), cces2010_module$respondent)
  expect_equal(saved$fit$k, ncol(cces2010_module) - 2)
  expect_identical(rownames(saved$fit2$w), cces2010_module$respondent)
})

test_that("the saved fit reproduces the archive estimates", {
  saved <- readRDS(system.file("extdata", "vignette_results.rds", package = "mixirt"))
  ref <- mixirt:::cces2010_reference
  idx <- match(names(saved$fit$x), ref$respondent)
  expect_false(anyNA(idx))
  expect_gt(cor(saved$fit$x, ref$x[idx]), 0.999)
  expect_equal(unname(saved$fit$p), unname(colMeans(ref[idx, c("w1", "w2", "w3")])), tolerance = 0.01)
  ref_type <- c("Downsian", "Conversian", "Inattentive")[max.col(as.matrix(ref[idx, c("w1", "w2", "w3")]))]
  expect_gt(mean(as.character(classify(saved$fit)) == ref_type), 0.99)
})

test_that("the saved results were produced by the current estimation code", {
  saved <- readRDS(system.file("extdata", "vignette_results.rds", package = "mixirt"))
  # A tiny seeded fit. A difference means the estimation code has changed
  # since the vignette results were saved: rerun data-raw/vignette_results.R.
  expect_equal(mixirt:::model_fingerprint(), saved$probe, tolerance = 1e-6)
})
