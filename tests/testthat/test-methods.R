# S3 methods: classify(), as.data.frame(), coef(), print(), summary().

sim_m <- small_sim(seed = 81, n = 300, k = 15)
fit_m <- mix_irt(sim_m$y, max_iter = 5, seed = 81, anchor = sim_m$x)

test_that("classify returns a factor of modal types", {
  cl <- classify(fit_m)
  expect_s3_class(cl, "factor")
  expect_identical(levels(cl), c("Downsian", "Conversian", "Inattentive"))
  expect_length(cl, fit_m$n)
  expect_false(anyNA(cl))

  # The modal type is the column of w with the largest probability.
  manual <- colnames(fit_m$w)[apply(fit_m$w, 1, which.max)]
  expect_identical(as.character(cl), manual)
})

test_that("as.data.frame gives one row per respondent with the expected columns", {
  df <- as.data.frame(fit_m)
  expect_s3_class(df, "data.frame")
  expect_identical(names(df),
                   c("respondent", "x", "Downsian", "Conversian", "Inattentive", "type"))
  expect_equal(nrow(df), fit_m$n)
  expect_identical(df$respondent, rownames(sim_m$y))
  expect_type(df$respondent, "character")
  expect_equal(df$x, unname(fit_m$x))
  expect_equal(df$Downsian, unname(fit_m$w[, "Downsian"]))
  expect_identical(df$type, classify(fit_m))
  expect_identical(rownames(df), as.character(seq_len(nrow(df))))
})

test_that("coef returns the item parameter table", {
  cf <- coef(fit_m)
  expect_s3_class(cf, "data.frame")
  expect_identical(names(cf), c("item", "intercept", "slope", "conversian_prob"))
  expect_equal(nrow(cf), fit_m$k)
  expect_identical(cf$item, colnames(sim_m$y))
  expect_identical(cf, fit_m$items)
  expect_true(all(cf$conversian_prob >= 0 & cf$conversian_prob <= 1))
})

test_that("print methods run quietly and return their argument invisibly", {
  expect_output(res <- withVisible(print(fit_m)), "Mixture IRT model")
  expect_false(res$visible)
  expect_identical(res$value, fit_m)

  expect_output(print(fit_m), "300 respondents, 15 items")
  expect_output(print(fit_m), "5 EM iterations")
  expect_output(print(fit_m), "Downsian")
  # Auto-printing (no explicit print()) dispatches to the same method.
  auto <- paste(utils::capture.output(fit_m), collapse = "\n")
  expect_match(auto, "Estimated type shares")
})

test_that("summary produces a summary.mix_irt object that prints", {
  s <- summary(fit_m)
  expect_s3_class(s, "summary.mix_irt")
  expect_named(s, c("n", "k", "iterations", "converged", "shares",
                    "modal_shares", "loglik", "downsian_x", "dropped_items"))
  expect_equal(s$n, fit_m$n)
  expect_equal(s$k, fit_m$k)
  expect_identical(s$shares, fit_m$p)
  expect_identical(s$loglik, fit_m$loglik)
  expect_equal(sum(s$modal_shares), 1)
  expect_length(s$downsian_x, 5)
  expect_identical(s$dropped_items, character(0))

  expect_output(res <- withVisible(print(s)), "Mixture IRT model")
  expect_false(res$visible)
  expect_output(print(s), "Type shares")
  expect_output(print(s), "Modal classification")
  expect_output(print(s), "Ideal points among modal Downsians")
  # Nothing was dropped, so that line should be absent.
  expect_false(grepl("Items dropped", paste(capture.output(print(s)), collapse = "\n")))
})

test_that("the fit object has the documented structure", {
  expect_s3_class(fit_m, "mix_irt")
  expect_named(fit_m, c("x", "w", "p", "items", "loglik", "iterations",
                        "converged", "n", "k", "kept_rows", "dropped_items",
                        "standardized", "call"))
  expect_identical(colnames(fit_m$w), c("Downsian", "Conversian", "Inattentive"))
  expect_identical(names(fit_m$p), colnames(fit_m$w))
  expect_equal(fit_m$p, colMeans(fit_m$w))
  expect_equal(sum(fit_m$p), 1)
  expect_equal(unname(rowSums(fit_m$w)), rep(1, fit_m$n), tolerance = 1e-12)
  expect_identical(names(fit_m$x), rownames(fit_m$w))
  expect_true(all(fit_m$kept_rows))
  expect_true(fit_m$standardized)
  expect_false(fit_m$converged)
  expect_type(fit_m$call, "language")

  # Ideal points are standardised.
  expect_equal(mean(fit_m$x), 0, tolerance = 1e-10)
  expect_equal(stats::sd(fit_m$x), 1, tolerance = 1e-10)
})
