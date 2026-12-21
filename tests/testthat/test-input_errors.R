# Input validation in mix_irt() and mix_irt_multi().

test_that("responses other than 0/1/NA are rejected", {
  y <- matrix(c(0, 1, 2, 1, 0, 1, 1, 0, 1), 3, 3)
  expect_error(mix_irt(y), "only 0, 1, or NA")

  y_neg <- matrix(c(0, 1, -1, 1, 0, 1), 3, 2)
  expect_error(mix_irt(y_neg), "only 0, 1, or NA")

  y_frac <- matrix(c(0, 0.5, 1, 1, 0, 1), 3, 2)
  expect_error(mix_irt(y_frac), "only 0, 1, or NA")

  # A 1-5 Likert-style coding is a common mistake.
  y_likert <- matrix(sample(1:5, 40, replace = TRUE), 10, 4)
  expect_error(mix_irt(y_likert), "Recode responses")
})

test_that("a single item is not enough", {
  y <- matrix(c(0, 1, 1, 0, 1), ncol = 1)
  expect_error(mix_irt(y), "At least 2 items")

  # Two columns of which one is entirely missing also leaves one item.
  y2 <- cbind(c(0, 1, 1, 0, 1), NA)
  expect_error(mix_irt(y2), "found 1")
})

test_that("non-matrix input is rejected", {
  expect_error(mix_irt(c(0, 1, 1, 0)), "matrix or data frame")
  expect_error(mix_irt(list(a = c(0, 1), b = c(1, 0))), "matrix or data frame")
  expect_error(mix_irt(NULL), "matrix or data frame")
})

test_that("an entirely missing matrix is rejected", {
  y <- matrix(NA_real_, 4, 3)
  expect_error(mix_irt(y), "no non-missing responses")
})

test_that("an anchor of the wrong length is rejected", {
  sim <- small_sim(seed = 71, n = 50, k = 6)
  expect_error(mix_irt(sim$y, anchor = 1:3), "anchor")
  expect_error(mix_irt(sim$y, anchor = c(sim$x, 0)), "one entry per row")
})

test_that("max_iter and n_conversian must be positive", {
  sim <- small_sim(seed = 72, n = 50, k = 6)
  expect_error(mix_irt(sim$y, max_iter = 0), "max_iter")
  expect_error(mix_irt_multi(sim$y, n_conversian = 0), "n_conversian")
})

test_that("logical and integer codings of 0/1 are accepted", {
  sim <- small_sim(seed = 73, n = 120, k = 8)
  y <- sim$y
  fit_num <- quick_fit(y, seed = 73)

  y_lgl <- y == 1
  expect_true(is.logical(y_lgl))
  fit_lgl <- quick_fit(y_lgl, seed = 73)
  expect_identical(fit_num$x, fit_lgl$x)
  expect_identical(fit_num$w, fit_lgl$w)

  y_int <- y
  storage.mode(y_int) <- "integer"
  fit_int <- quick_fit(y_int, seed = 73)
  expect_identical(fit_num$x, fit_int$x)
  expect_identical(fit_num$w, fit_int$w)
})

test_that("missing dimnames are filled in", {
  sim <- small_sim(seed = 74, n = 60, k = 6)
  y <- unname(sim$y)
  fit <- quick_fit(y, seed = 74)
  expect_identical(rownames(fit$w), as.character(seq_len(60)))
  expect_identical(names(fit$x), as.character(seq_len(60)))
  expect_identical(fit$items$item, paste0("item", 1:6))
})

test_that("character, logical, factor, and integer 0/1 columns are converted", {
  sim <- small_sim(seed = 75, n = 120, k = 6)
  y <- sim$y
  fit_num <- quick_fit(as.data.frame(y), seed = 75)

  d <- as.data.frame(y)
  d[[1]] <- d[[1]] == 1                        # logical
  d[[2]] <- as.character(d[[2]])               # "0" / "1"
  d[[3]] <- factor(d[[3]], levels = c(0, 1))   # factor with levels "0", "1"
  d[[4]] <- as.integer(d[[4]])                 # integer
  fit_mix <- quick_fit(d, seed = 75)
  expect_identical(fit_num$x, fit_mix$x)
  expect_identical(fit_num$w, fit_mix$w)
  expect_identical(fit_num$items, fit_mix$items)

  # Empty strings and "NA" in a character column count as missing.
  d2 <- as.data.frame(y)
  d2[[2]] <- as.character(d2[[2]])
  d2[[2]][1:2] <- c("", "NA")
  y_na <- y
  y_na[1:2, 2] <- NA
  expect_identical(quick_fit(d2, seed = 75)$w, quick_fit(y_na, seed = 75)$w)

  # A character matrix is accepted too.
  y_chr <- y
  storage.mode(y_chr) <- "character"
  fit_chr <- quick_fit(y_chr, seed = 75)
  expect_identical(fit_num$x, fit_chr$x)
})

test_that("non-numeric responses are an error rather than silently dropped", {
  d <- data.frame(i1 = factor(c("yes", "no", "yes", "yes")),
                  i2 = c(0, 1, 1, 0), i3 = c(1, 1, 0, 0))
  expect_error(mix_irt(d), "non-numeric responses in column `i1`", fixed = TRUE)
  d2 <- data.frame(i1 = c("0", "1", "x", "1"), i2 = c(0, 1, 1, 0),
                   i3 = c(1, 1, 0, 0), stringsAsFactors = FALSE)
  expect_error(mix_irt(d2), "'x'", fixed = TRUE)
  d3 <- data.frame(i2 = c(0, 1, 1, 0), i3 = c(1, 1, 0, 0))
  d3$i1 <- list(1, 0, 1, 1)
  expect_error(mix_irt(d3), "unsupported type in column `i1`", fixed = TRUE)
  y_chr <- matrix(c("0", "1", "yes", "1", "0", "1"), 3, 2)
  expect_error(mix_irt(y_chr), "non-numeric responses (for example 'yes')", fixed = TRUE)
})

test_that("fitting arguments are validated", {
  sim <- small_sim(seed = 76, n = 50, k = 6)
  expect_error(mix_irt(sim$y, prior = c(1, 1)), "prior")
  expect_error(mix_irt(sim$y, prior = c(5, 0, 1)), "prior")
  expect_error(mix_irt(sim$y, n_draws = 0), "n_draws")
  expect_error(mix_irt(sim$y, inner_iter = 0), "inner_iter")
  expect_error(mix_irt(sim$y, tol = -1), "tol")
  expect_error(mix_irt(sim$y, max_iter = NA), "max_iter")
  expect_error(mix_irt(sim$y, max_iter = c(2, 3)), "max_iter")
})

test_that("at least two respondents with responses are required", {
  sim <- small_sim(seed = 77, n = 50, k = 6)
  expect_error(mix_irt(sim$y[1, , drop = FALSE]), "At least 2 respondents")
  y <- sim$y[1:3, ]
  y[2:3, ] <- NA
  expect_error(mix_irt(y), "found 1")
})

test_that("anchor accepts factors and warns when it cannot orient the sign", {
  sim <- small_sim(seed = 78, n = 200, k = 10)
  fit_num <- quick_fit(sim$y, seed = 78, anchor = sim$x)
  # A party-id-like factor whose codes increase with the ideal point.
  pid <- cut(sim$x, c(-Inf, -0.3, 0.3, Inf), labels = c("D", "I", "R"))
  expect_s3_class(pid, "factor")
  fit_fac <- quick_fit(sim$y, seed = 78, anchor = pid)
  expect_identical(fit_fac$x, fit_num$x)
  fit_lgl <- quick_fit(sim$y, seed = 78, anchor = sim$x > 0)
  expect_identical(fit_lgl$x, fit_num$x)

  expect_warning(quick_fit(sim$y, seed = 78, anchor = rep(NA_real_, 200)),
                 "fewer than 3")
  one <- rep(NA_real_, 200)
  one[1] <- 1
  expect_warning(quick_fit(sim$y, seed = 78, anchor = one), "fewer than 3")
  expect_warning(quick_fit(sim$y, seed = 78, anchor = rep(1, 200)), "constant")
  expect_error(quick_fit(sim$y, seed = 78, anchor = as.character(sim$x)), "numeric")
})
