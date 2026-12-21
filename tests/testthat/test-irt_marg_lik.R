# Parity between the Rcpp marginal likelihood and a pure-R reference.
# The reference implementation irt_marg_lik_r() lives in helper-data.R.

test_that("Rcpp irt_marg_lik matches the pure-R implementation with NAs", {
  set.seed(31)
  n <- 30
  k <- 8
  y <- matrix(stats::rbinom(n * k, 1, 0.5), n, k)
  # Sprinkle missing responses, including a fully-missing row.
  y[sample(length(y), 40)] <- NA
  y[5, ] <- NA
  x <- stats::rnorm(25)
  a <- stats::runif(k, -2, 2)
  b <- stats::runif(k, -3, 3)

  expect_true(anyNA(y))
  cpp <- mixirt:::irt_marg_lik(y, x, a, b)
  ref <- irt_marg_lik_r(y, x, a, b)

  expect_length(cpp, n)
  expect_true(all(is.finite(cpp)))
  expect_equal(cpp, ref, tolerance = 1e-10)
  # A row with no responses has likelihood 1 under every draw.
  expect_equal(cpp[5], 0, tolerance = 1e-12)
})

test_that("Rcpp irt_marg_lik matches the pure-R implementation without NAs", {
  set.seed(32)
  y <- matrix(stats::rbinom(30 * 8, 1, 0.4), 30, 8)
  x <- stats::rnorm(40)
  a <- stats::rnorm(8)
  b <- stats::rnorm(8)
  expect_equal(mixirt:::irt_marg_lik(y, x, a, b), irt_marg_lik_r(y, x, a, b),
               tolerance = 1e-10)
})

test_that("with a single draw the marginal likelihood is the conditional one", {
  set.seed(33)
  y <- matrix(stats::rbinom(10 * 6, 1, 0.5), 10, 6)
  y[2, 3] <- NA
  a <- stats::rnorm(6)
  b <- stats::rnorm(6)
  x0 <- 0.7
  p <- stats::plogis(a + b * x0)
  ll <- rowSums(ifelse(is.na(y), 0, ifelse(y == 1, log(rep(p, each = 10)),
                                            log(1 - rep(p, each = 10)))))
  expect_equal(mixirt:::irt_marg_lik(y, x0, a, b), ll, tolerance = 1e-10)
})
