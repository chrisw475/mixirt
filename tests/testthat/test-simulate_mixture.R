# simulate_mixture(): output shapes, types, reproducibility, and content.

test_that("simulate_mixture returns objects of the right shape", {
  n <- 120
  k <- 9
  sim <- simulate_mixture(n = n, k = k, seed = 1)

  expect_type(sim, "list")
  expect_named(sim, c("y", "type", "x", "a", "b", "conversian_probs"))

  expect_true(is.matrix(sim$y))
  expect_equal(dim(sim$y), c(n, k))
  expect_identical(rownames(sim$y), as.character(seq_len(n)))
  expect_identical(colnames(sim$y), sprintf("item%02d", seq_len(k)))

  expect_length(sim$type, n)
  expect_length(sim$x, n)
  expect_length(sim$a, k)
  expect_length(sim$b, k)
  expect_length(sim$conversian_probs, k)
})

test_that("type is a factor with the three mixture levels", {
  sim <- simulate_mixture(n = 500, k = 10, seed = 2)
  expect_s3_class(sim$type, "factor")
  expect_identical(levels(sim$type), c("Downsian", "Conversian", "Inattentive"))
  # With the default type probabilities all three types should appear.
  expect_true(all(table(sim$type) > 0))
})

test_that("true ideal points are present exactly for Downsians", {
  sim <- simulate_mixture(n = 300, k = 10, seed = 3)
  is_down <- sim$type == "Downsian"
  expect_true(all(is.finite(sim$x[is_down])))
  expect_true(all(is.na(sim$x[!is_down])))
})

test_that("responses are 0/1 with no missing values", {
  sim <- simulate_mixture(n = 200, k = 12, seed = 4)
  expect_false(anyNA(sim$y))
  expect_true(all(sim$y %in% c(0, 1)))
  expect_type(sim$y, "double")
  # Both response values occur.
  expect_true(any(sim$y == 0) && any(sim$y == 1))
})

test_that("item parameters follow the documented distributions", {
  sim <- simulate_mixture(n = 50, k = 200, seed = 5)
  expect_true(all(sim$a > -3 & sim$a < 3))
  # Slopes are drawn from (-3, -1) or (1, 3): every item discriminates.
  expect_true(all(abs(sim$b) > 1 & abs(sim$b) < 3))
  expect_true(any(sim$b < 0) && any(sim$b > 0))
  expect_true(all(sim$conversian_probs > 0.1 & sim$conversian_probs < 0.9))
})

test_that("the same seed reproduces the simulation exactly", {
  s1 <- simulate_mixture(n = 100, k = 8, seed = 123)
  s2 <- simulate_mixture(n = 100, k = 8, seed = 123)
  expect_identical(s1, s2)

  s3 <- simulate_mixture(n = 100, k = 8, seed = 124)
  expect_false(identical(s1$y, s3$y))
})

test_that("simulate_mixture with a seed leaves the caller's RNG untouched", {
  set.seed(77)
  before <- stats::runif(3)
  set.seed(77)
  invisible(simulate_mixture(n = 50, k = 5, seed = 1))
  after <- stats::runif(3)
  expect_identical(before, after)
})

test_that("supplied conversian_probs are used and validated", {
  cp <- seq(0.2, 0.8, length.out = 6)
  sim <- simulate_mixture(n = 400, k = 6, type_probs = c(0, 1, 0),
                          conversian_probs = cp, seed = 6)
  expect_identical(sim$conversian_probs, cp)
  expect_true(all(sim$type == "Conversian"))
  # Observed item means should be close to the supplied probabilities.
  expect_true(all(abs(colMeans(sim$y) - cp) < 0.12))

  expect_error(simulate_mixture(n = 10, k = 6, conversian_probs = c(0.5, 0.5)))
})

test_that("degenerate type probabilities produce a single type", {
  s_down <- simulate_mixture(n = 40, k = 5, type_probs = c(1, 0, 0), seed = 7)
  expect_true(all(s_down$type == "Downsian"))
  expect_true(all(is.finite(s_down$x)))

  s_inatt <- simulate_mixture(n = 40, k = 5, type_probs = c(0, 0, 1), seed = 7)
  expect_true(all(s_inatt$type == "Inattentive"))
  expect_true(all(is.na(s_inatt$x)))
  expect_true(all(s_inatt$y %in% c(0, 1)))

  expect_error(simulate_mixture(n = 10, k = 5, type_probs = c(0.5, 0.5)))
  expect_error(simulate_mixture(n = 10, k = 5, type_probs = c(-1, 1, 1)))
})
