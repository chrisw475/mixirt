# Seeding: identical results for identical seeds, and no side effects on the
# caller's random number stream.

test_that("the same seed gives bitwise-identical fits", {
  sim <- small_sim(seed = 61, n = 200, k = 12)
  fit_a <- quick_fit(sim$y, seed = 7)
  fit_b <- quick_fit(sim$y, seed = 7)

  keep <- c("x", "w", "p", "items", "loglik", "iterations", "converged",
            "n", "k", "kept_rows", "dropped_items", "standardized")
  expect_identical(fit_a[keep], fit_b[keep])
})

test_that("different seeds give different fits", {
  sim <- small_sim(seed = 62, n = 200, k = 12)
  fit_a <- quick_fit(sim$y, seed = 7)
  fit_c <- quick_fit(sim$y, seed = 8)
  expect_false(identical(fit_a$w, fit_c$w))
  expect_false(identical(fit_a$loglik, fit_c$loglik))
})

test_that("a seeded fit restores the caller's RNG stream", {
  sim <- small_sim(seed = 63, n = 150, k = 10)

  set.seed(2024)
  before <- stats::runif(5)

  set.seed(2024)
  invisible(quick_fit(sim$y, seed = 1))
  after <- stats::runif(5)

  expect_identical(before, after)
})

test_that("a seeded fit does not create .Random.seed when none existed", {
  sim <- small_sim(seed = 64, n = 100, k = 8)
  if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) {
    rm(".Random.seed", envir = globalenv())
  }
  invisible(quick_fit(sim$y, seed = 1))
  expect_false(exists(".Random.seed", envir = globalenv(), inherits = FALSE))
})

test_that("without a seed the fit uses and advances the caller's stream", {
  sim <- small_sim(seed = 65, n = 150, k = 10)

  set.seed(99)
  fit_a <- quick_fit(sim$y, seed = NULL)
  set.seed(99)
  fit_b <- quick_fit(sim$y, seed = NULL)
  expect_identical(fit_a$w, fit_b$w)
  expect_identical(fit_a$x, fit_b$x)

  # The stream has moved on: the next draw differs from a fresh draw.
  set.seed(99)
  fresh <- stats::runif(1)
  set.seed(99)
  invisible(quick_fit(sim$y, seed = NULL))
  advanced <- stats::runif(1)
  expect_false(identical(fresh, advanced))
})

test_that("mix_irt_multi is reproducible with a seed", {
  sim <- small_sim(seed = 66, n = 200, k = 10)
  m1 <- mix_irt_multi(sim$y, n_conversian = 2, max_iter = 3, n_draws = 200, seed = 5)
  m2 <- mix_irt_multi(sim$y, n_conversian = 2, max_iter = 3, n_draws = 200, seed = 5)
  expect_identical(m1$w, m2$w)
  expect_identical(m1$round, m2$round)
  expect_identical(m1$x, m2$x)
})
