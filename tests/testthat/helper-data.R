# Shared helpers for the mixirt test suite.
#
# Small simulated data sets and a cheap fit configuration are reused across
# several test files so that the whole suite stays fast. Every fit here is
# seeded, so results are reproducible run to run.

# A small simulated data set (300 respondents, 15 items). Cheap to
# generate, so each test file calls this rather than sharing state.
small_sim <- function(seed = 42, n = 300, k = 15) {
  simulate_mixture(n = n, k = k, seed = seed)
}

# A quick fit: few EM iterations and few ideal-point draws. Enough to
# exercise every code path, not intended to recover the truth well.
quick_fit <- function(y, seed = 42, ...) {
  mix_irt(y, max_iter = 3, inner_iter = 20, n_draws = 200, seed = seed, ...)
}

# Pure-R reference implementation of the marginal IRT likelihood, used to
# check the Rcpp version (src/irt_marg_lik.cpp). For each ideal-point draw
# x[i], the log-likelihood of every row of y is summed over the answered
# items; the marginal likelihood is the average likelihood over draws. Like
# the C++ code it works in log space (stable log-sigmoid, log-sum-exp over
# draws), so it is a valid reference even when the naive
# log(rowMeans(exp(ll))) would underflow to -Inf.
irt_marg_lik_r <- function(y, x, a, b) {
  n <- nrow(y)
  m <- length(x)
  ll <- matrix(NA_real_, n, m)
  for (i in seq_len(m)) {
    eta <- a + b * x[i]
    lp1 <- ifelse(eta >= 0, -log1p(exp(-eta)), eta - log1p(exp(eta)))
    lp0 <- lp1 - eta
    L1 <- matrix(lp1, n, ncol(y), byrow = TRUE)
    L0 <- matrix(lp0, n, ncol(y), byrow = TRUE)
    term <- ifelse(y == 1, L1, L0)
    term[is.na(y)] <- 0
    ll[, i] <- rowSums(term)
  }
  mx <- apply(ll, 1, max)
  mx + log(rowMeans(exp(ll - mx)))
}
