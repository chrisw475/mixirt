# Numerical stability: the C++ marginal likelihood on long questionnaires
# and extreme predictors, the Conversian probabilities at the boundary, and
# the guard against a collapsed Downsian share. Each case drove the original
# code to -Inf or an obscure error.

test_that("irt_marg_lik stays finite with thousands of items", {
  # 100 Downsians answering 2,000 items: for many respondents every draw's
  # conditional log-likelihood is below -745, where exp() underflows to 0.
  sim <- simulate_mixture(n = 100, k = 2000, type_probs = c(1, 0, 0), seed = 21)
  set.seed(21)
  x <- stats::rnorm(200)
  cpp <- mixirt:::irt_marg_lik(sim$y, x, sim$a, sim$b)
  ref <- irt_marg_lik_r(sim$y, x, sim$a, sim$b)
  expect_length(cpp, 100)
  expect_true(all(is.finite(cpp)))
  expect_equal(cpp, ref, tolerance = 1e-10)

  # The same quantity averaged on the natural scale, as the original code
  # did, underflows for some respondents; that is what the test guards.
  ll <- sapply(x, function(xi) {
    P <- matrix(stats::plogis(sim$a + sim$b * xi), 100, 2000, byrow = TRUE)
    rowSums(ifelse(sim$y == 1, log(P), log(1 - P)))
  })
  naive <- log(rowMeans(exp(ll)))
  expect_true(any(!is.finite(naive)))
})

test_that("irt_marg_lik uses a stable log-sigmoid for extreme predictors", {
  # A '0' response with eta = 40: 1 - plogis(40) rounds to exactly 0.
  expect_equal(mixirt:::irt_marg_lik(matrix(0, 1, 1), x = 0, a = 40, b = 1),
               -log1p(exp(40)), tolerance = 1e-12)
  # A '1' response with eta = -800: exp(800) overflows in 1 / (1 + exp(-eta)).
  expect_equal(mixirt:::irt_marg_lik(matrix(1, 1, 1), x = 0, a = -800, b = 1),
               -800, tolerance = 1e-12)
  # Two draws, one of them extreme, are averaged correctly.
  y <- matrix(c(1, 0), 1, 2)
  expect_equal(mixirt:::irt_marg_lik(y, x = c(0, -50), a = c(1, -2), b = c(2, 3)),
               irt_marg_lik_r(y, x = c(0, -50), a = c(1, -2), b = c(2, 3)),
               tolerance = 1e-10)
})

test_that("irt_marg_lik validates its inputs", {
  y <- matrix(c(0, 1, 1, 0), 2, 2)
  expect_error(mixirt:::irt_marg_lik(y, 0, a = 1, b = c(1, 1)), "one entry per column")
  expect_error(mixirt:::irt_marg_lik(y, numeric(0), a = c(1, 1), b = c(1, 1)),
               "at least one draw")
})

test_that("mix_irt recovers the types with 2,000 items", {
  sim <- simulate_mixture(n = 150, k = 2000, seed = 3)
  fit <- mix_irt(sim$y, max_iter = 5, inner_iter = 10, n_draws = 100, seed = 3)
  expect_true(all(is.finite(fit$loglik)))
  expect_false(anyNA(fit$w))
  truth_p <- as.numeric(prop.table(table(sim$type)))
  expect_true(all(abs(fit$p - truth_p) < 0.05))
  expect_gt(mean(classify(fit) == sim$type), 0.95)
})

test_that("a collapsed Downsian share gives a clear error", {
  sim <- small_sim(seed = 22, n = 100, k = 10)
  # Pretend every respondent is impossible under the IRT model.
  testthat::local_mocked_bindings(
    irt_marg_lik = function(y, x, a, b) rep(-Inf, nrow(y)),
    .package = "mixirt"
  )
  expect_error(mix_irt(sim$y, max_iter = 3, seed = 22), "Downsian share collapsed")
})

test_that("a unanimous Conversian item is uninformative for a dissenter", {
  # Respondent 4 dissents on item 1 but carries no Conversian weight, so the
  # weighted mean of item 1 is exactly 1. As in the original code the dissent
  # contributes 0, not -Inf, to respondent 4's Conversian log-likelihood; the
  # roxygen note on conversian_loglik() in R/type_loglik.R explains why a
  # clamp is deliberately not applied (it traps the EM with many items).
  y <- rbind(c(1, 1, 0), c(1, 0, 1), c(1, 1, 1), c(0, 1, 1))
  r <- mixirt:::conversian_loglik(y, w = c(1, 1, 1, 0))
  expect_equal(unname(r$ivp), c(1, 2 / 3, 2 / 3))
  expect_equal(unname(r$lk[4]), 2 * log(2 / 3))
  expect_true(all(is.finite(r$lk)))
})
