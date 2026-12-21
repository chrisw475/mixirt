# Type and ideal-point recovery on simulated data with known truth.

test_that("mix_irt recovers types and ideal points on simulated data", {
  sim <- simulate_mixture(n = 600, k = 20, seed = 11)
  fit <- mix_irt(sim$y, max_iter = 10, seed = 11, anchor = sim$x)

  expect_s3_class(fit, "mix_irt")
  expect_equal(fit$n, 600)
  expect_equal(fit$k, 20)
  expect_equal(fit$iterations, 10)
  expect_length(fit$loglik, 10)
  expect_true(all(is.finite(fit$loglik)))

  # Modal classification should agree with the truth for at least 90% of
  # respondents.
  est <- classify(fit)
  agreement <- mean(est == sim$type)
  expect_gte(agreement, 0.90)

  # Among true Downsians the estimated ideal points should track the truth,
  # with the sign oriented by the anchor (positive correlation).
  is_down <- sim$type == "Downsian"
  rho <- stats::cor(fit$x[is_down], sim$x[is_down])
  expect_gt(rho, 0.8)

  # Estimated mixing proportions should be in the neighbourhood of the true
  # type shares.
  truth_p <- as.numeric(prop.table(table(sim$type)))
  expect_true(all(abs(fit$p - truth_p) < 0.10))

  # Item slopes should be oriented and scaled like the true slopes, since
  # ideal points are standardised and the true ideal points are N(0, 1).
  expect_gt(stats::cor(fit$items$slope, sim$b), 0.8)
})

test_that("Conversian item probabilities are recovered", {
  sim <- simulate_mixture(n = 600, k = 20, seed = 12)
  fit <- mix_irt(sim$y, max_iter = 10, seed = 12, anchor = sim$x)
  expect_gt(stats::cor(fit$items$conversian_prob, sim$conversian_probs), 0.8)
})
