# Internal helpers: rdirichlet, softmax_rows, logsumexp_rows, wpca, vlog,
# conversian_loglik, inattentive_loglik.

test_that("rdirichlet draws valid probability vectors", {
  set.seed(1)
  d <- mixirt:::rdirichlet(50, alpha = c(5, 1, 1))
  expect_identical(dim(d), c(50L, 3L))
  expect_equal(unname(rowSums(d)), rep(1, 50))
  expect_true(all(d >= 0 & d <= 1))
  # With alpha = (5, 1, 1) the first component dominates on average.
  expect_gt(mean(d[, 1]), mean(d[, 2]))
})

test_that("softmax_rows and logsumexp_rows are numerically stable", {
  loga <- matrix(c(-1, 0, 1,
                   -1000, -1001, -1002,
                   500, 500, 500), 3, 3, byrow = TRUE)
  sm <- mixirt:::softmax_rows(loga)
  expect_identical(dim(sm), dim(loga))
  expect_equal(unname(rowSums(sm)), rep(1, 3))
  expect_false(anyNA(sm))
  expect_equal(sm[1, ], exp(loga[1, ]) / sum(exp(loga[1, ])))
  expect_equal(sm[3, ], rep(1 / 3, 3))

  lse <- mixirt:::logsumexp_rows(loga)
  expect_equal(lse[1], log(sum(exp(loga[1, ]))))
  expect_equal(lse[2], -1000 + log(1 + exp(-1) + exp(-2)))
  expect_equal(lse[3], 500 + log(3))
})

test_that("wpca without weights matches prcomp", {
  set.seed(2)
  x <- matrix(stats::rnorm(60 * 5), 60, 5)
  res <- mixirt:::wpca(x)
  pr <- stats::prcomp(x, center = TRUE, scale. = FALSE)
  expect_equal(res$xMean, colMeans(x))
  expect_equal(abs(res$pc[, 1]), abs(unname(pr$x[, 1])))
  expect_equal(abs(res$vt[1, ]), abs(unname(pr$rotation[, 1])))
  # Singular values of the centred matrix: d = sdev * sqrt(n - 1).
  expect_equal(res$d, pr$sdev * sqrt(59))
})

test_that("wpca with equal weights equals the unweighted case", {
  set.seed(3)
  x <- matrix(stats::rnorm(40 * 4), 40, 4)
  r0 <- mixirt:::wpca(x)
  r1 <- mixirt:::wpca(x, w = rep(2, 40))
  expect_equal(r0$xMean, r1$xMean)
  expect_equal(abs(r0$pc), abs(r1$pc))
  expect_equal(abs(r0$vt), abs(r1$vt))
  # Weights are normalised to sum to one, so the weighted SVD is taken of
  # x / sqrt(n): singular values shrink by sqrt(n) relative to the
  # unweighted case.
  expect_equal(r0$d, r1$d * sqrt(40))
})

test_that("wpca uses weighted column means and rejects bad weights", {
  set.seed(4)
  x <- matrix(stats::rnorm(30 * 3), 30, 3)
  w <- stats::runif(30)
  res <- mixirt:::wpca(x, w = w)
  expect_equal(res$xMean, as.vector((w / sum(w)) %*% x))
  # Zero-weight rows still get finite scores.
  w0 <- w
  w0[1:5] <- 0
  res0 <- mixirt:::wpca(x, w = w0)
  expect_true(all(is.finite(res0$pc)))
  expect_error(mixirt:::wpca(x, w = c(NA, w[-1])), "missing")
  expect_error(mixirt:::wpca(x, w = -w), "non-negative")
})

test_that("vlog handles zero probabilities and preserves shape", {
  a <- matrix(c(0, 1, NA, 1), 2, 2)
  b <- matrix(c(0, 0.5, 0.5, 1), 2, 2)
  out <- mixirt:::vlog(a, b)
  expect_identical(dim(out), dim(a))
  expect_equal(out[1, 1], 0)               # 0 * log(0) -> 0
  expect_equal(out[2, 1], log(0.5))
  expect_true(is.na(out[1, 2]))            # NA response propagates
  expect_equal(out[2, 2], 0)               # 1 * log(1)
  # A plain vector input gives a plain vector output.
  expect_null(dim(mixirt:::vlog(c(0, 1, NA), c(0, 0.5, 0.5))))
})

test_that("inattentive_loglik counts answered items", {
  # Row 1 answers two items, row 2 answers one.
  y <- matrix(c(0, 1, NA,
                1, NA, NA), 2, 3, byrow = TRUE)
  expect_equal(mixirt:::inattentive_loglik(y), c(2, 1) * log(0.5))
})

test_that("conversian_loglik matches a manual weighted Bernoulli calculation", {
  set.seed(5)
  y <- matrix(stats::rbinom(20 * 4, 1, 0.3), 20, 4)
  y[c(3, 7), 2] <- NA
  w <- stats::runif(20)
  res <- mixirt:::conversian_loglik(y, w)

  ivp <- sapply(seq_len(4), function(j) {
    ok <- !is.na(y[, j])
    sum(w[ok] * y[ok, j]) / sum(w[ok])
  })
  expect_equal(unname(res$ivp), ivp)
  expect_length(res$lk, 20)
  lk <- sapply(seq_len(20), function(i) {
    ok <- !is.na(y[i, ])
    sum(stats::dbinom(y[i, ok], 1, ivp[ok], log = TRUE))
  })
  expect_equal(unname(res$lk), lk)

  # An item with no responses gets probability 0.5.
  y_na <- y
  y_na[, 4] <- NA
  expect_equal(unname(mixirt:::conversian_loglik(y_na, w)$ivp[4]), 0.5)
})

test_that("vlog recycles a shorter probability vector", {
  a <- matrix(c(0, 1, NA, 1), 2, 2)
  out <- mixirt:::vlog(a, 0.5)
  expect_identical(dim(out), dim(a))
  expect_equal(out[1, 1], 0)
  expect_equal(out[2, 1], log(0.5))
  expect_true(is.na(out[1, 2]))
  # A probability vector recycled down the columns of a matrix.
  out2 <- mixirt:::vlog(a, c(0.25, 0.5))
  expect_identical(dim(out2), dim(a))
  expect_equal(out2[2, 1], log(0.5))
  expect_equal(out2[2, 2], log(0.5))
})

test_that("wpca rejects all-zero weights", {
  set.seed(6)
  x <- matrix(stats::rnorm(20), 10, 2)
  expect_error(mixirt:::wpca(x, w = rep(0, 10)), "positive")
})
