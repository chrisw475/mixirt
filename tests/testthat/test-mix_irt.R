# Behaviour of mix_irt() options: standardisation, anchoring, convergence,
# verbosity.

test_that("standardisation rescales ideal points without changing fitted probabilities", {
  sim <- small_sim(seed = 91, n = 200, k = 12)
  fit_s <- quick_fit(sim$y, seed = 91, standardize = TRUE)
  fit_u <- quick_fit(sim$y, seed = 91, standardize = FALSE)

  expect_true(fit_s$standardized)
  expect_false(fit_u$standardized)
  expect_equal(mean(fit_s$x), 0, tolerance = 1e-10)
  expect_equal(stats::sd(fit_s$x), 1, tolerance = 1e-10)

  # Type probabilities do not depend on the scale of x.
  expect_identical(fit_s$w, fit_u$w)
  expect_identical(fit_s$items$conversian_prob, fit_u$items$conversian_prob)

  # The linear predictor a + b x is invariant to the affine rescaling.
  eta_s <- cbind(1, fit_s$x) %*% rbind(fit_s$items$intercept, fit_s$items$slope)
  eta_u <- cbind(1, fit_u$x) %*% rbind(fit_u$items$intercept, fit_u$items$slope)
  expect_equal(eta_s, eta_u, tolerance = 1e-8)

  # The two sets of ideal points are the same up to location and scale.
  expect_equal(abs(stats::cor(fit_s$x, fit_u$x)), 1, tolerance = 1e-10)
})

test_that("anchor orients the sign of the ideal points", {
  sim <- small_sim(seed = 92, n = 300, k = 15)
  fit_pos <- mix_irt(sim$y, max_iter = 5, seed = 92, anchor = sim$x)
  fit_neg <- mix_irt(sim$y, max_iter = 5, seed = 92, anchor = -sim$x)

  is_down <- sim$type == "Downsian"
  expect_gt(stats::cor(fit_pos$x[is_down], sim$x[is_down]), 0)
  expect_lt(stats::cor(fit_neg$x[is_down], sim$x[is_down]), 0)

  # Flipping the anchor flips x and the slopes, and nothing else.
  expect_equal(fit_neg$x, -fit_pos$x)
  expect_equal(fit_neg$items$slope, -fit_pos$items$slope)
  expect_identical(fit_neg$items$intercept, fit_pos$items$intercept)
  expect_identical(fit_neg$w, fit_pos$w)
  expect_identical(fit_neg$loglik, fit_pos$loglik)

  # Without an anchor, the fit equals one of the two orientations.
  fit_none <- mix_irt(sim$y, max_iter = 5, seed = 92)
  expect_true(isTRUE(all.equal(fit_none$x, fit_pos$x)) ||
                isTRUE(all.equal(fit_none$x, fit_neg$x)))

  # An anchor with missing values (like party id) is fine.
  anchor_na <- sim$x
  anchor_na[sample(length(anchor_na), 50)] <- NA
  fit_na <- mix_irt(sim$y, max_iter = 5, seed = 92, anchor = anchor_na)
  expect_gt(stats::cor(fit_na$x[is_down], sim$x[is_down]), 0)
})

test_that("tol stops the EM loop early and marks convergence", {
  sim <- small_sim(seed = 93, n = 150, k = 10)
  # A tolerance of 1 is met at the first check (iteration 2).
  fit <- mix_irt(sim$y, max_iter = 10, inner_iter = 20, n_draws = 200,
                 tol = 1, seed = 93)
  expect_true(fit$converged)
  expect_equal(fit$iterations, 2)
  expect_length(fit$loglik, 2)
  expect_output(print(fit), "2 EM iterations (converged)", fixed = TRUE)

  # The default tol = 0 never converges: all iterations run.
  fit0 <- mix_irt(sim$y, max_iter = 4, inner_iter = 20, n_draws = 200, seed = 93)
  expect_false(fit0$converged)
  expect_equal(fit0$iterations, 4)
  expect_length(fit0$loglik, 4)

  # A single iteration is allowed.
  fit1 <- mix_irt(sim$y, max_iter = 1, inner_iter = 20, n_draws = 200, seed = 93)
  expect_equal(fit1$iterations, 1)
  expect_output(print(fit1), "1 EM iteration\n", fixed = TRUE)
})

test_that("verbose = TRUE reports progress as messages", {
  sim <- small_sim(seed = 94, n = 100, k = 8)
  expect_message(
    mix_irt(sim$y, max_iter = 2, inner_iter = 10, n_draws = 100,
            seed = 94, verbose = TRUE),
    "iteration  1  loglik"
  )
  expect_silent(
    mix_irt(sim$y, max_iter = 2, inner_iter = 10, n_draws = 100,
            seed = 94, verbose = FALSE)
  )
})

test_that("the log-likelihood improves over EM iterations", {
  sim <- small_sim(seed = 95, n = 400, k = 15)
  fit <- mix_irt(sim$y, max_iter = 6, seed = 95)
  expect_true(all(is.finite(fit$loglik)))
  expect_gt(fit$loglik[6], fit$loglik[1])
})

test_that("the prior argument changes the starting draws", {
  sim <- small_sim(seed = 96, n = 100, k = 8)
  f1 <- quick_fit(sim$y, seed = 96, prior = c(5, 1, 1))
  f2 <- quick_fit(sim$y, seed = 96, prior = c(1, 1, 1))
  expect_false(identical(f1$w, f2$w))
})
