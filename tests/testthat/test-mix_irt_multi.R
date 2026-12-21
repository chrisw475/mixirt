# mix_irt_multi(): the drop-and-refit extension with several Conversian
# groups.

sim_2 <- simulate_mixture(n = 400, k = 15, seed = 7)
fit_2 <- mix_irt_multi(sim_2$y, n_conversian = 2, max_iter = 5, seed = 7,
                       anchor = sim_2$x)

test_that("mix_irt_multi returns the documented structure", {
  expect_s3_class(fit_2, "mix_irt_multi")
  expect_named(fit_2, c("fits", "w", "x", "round", "p", "n", "k", "kept_rows", "call"))
  expect_length(fit_2$fits, 2)
  expect_s3_class(fit_2$fits[[1]], "mix_irt")
  expect_s3_class(fit_2$fits[[2]], "mix_irt")
  expect_equal(fit_2$n, 400)
  expect_equal(fit_2$k, 15)
  expect_true(all(fit_2$kept_rows))
  expect_identical(colnames(fit_2$w),
                   c("Downsian", "Conversian1", "Conversian2", "Inattentive"))
  expect_identical(rownames(fit_2$w), rownames(sim_2$y))
  expect_identical(names(fit_2$p), colnames(fit_2$w))
  expect_equal(fit_2$p, colMeans(fit_2$w))
})

test_that("rows of w sum to one and probabilities are valid", {
  expect_equal(unname(rowSums(fit_2$w)), rep(1, fit_2$n), tolerance = 1e-12)
  expect_true(all(fit_2$w >= 0 & fit_2$w <= 1))
  expect_false(anyNA(fit_2$w))
})

test_that("round records the last fitting round of each respondent", {
  expect_type(fit_2$round, "integer")
  expect_length(fit_2$round, fit_2$n)
  expect_false(anyNA(fit_2$round))
  expect_true(all(fit_2$round %in% 1:2))
  expect_true(any(fit_2$round == 1) && any(fit_2$round == 2))

  # Respondents removed after round 1 are exactly the modal Conversians of
  # the round-1 fit; round 2 was fit on the rest.
  conv1 <- classify(fit_2$fits[[1]]) == "Conversian"
  expect_identical(unname(fit_2$round == 1), unname(conv1))
  expect_equal(fit_2$fits[[2]]$n, sum(!conv1))
  expect_identical(rownames(fit_2$fits[[2]]$w), rownames(sim_2$y)[!conv1])
})

test_that("classify uses the Conversian1/Conversian2 levels", {
  cl <- classify(fit_2)
  expect_s3_class(cl, "factor")
  expect_identical(levels(cl),
                   c("Downsian", "Conversian1", "Conversian2", "Inattentive"))
  expect_length(cl, fit_2$n)
  expect_identical(as.character(cl)[fit_2$round == 1], rep("Conversian1", sum(fit_2$round == 1)))
  expect_true(all(cl[fit_2$round == 2] != "Conversian1"))
})

test_that("Conversian mass sits in the group of each respondent's last round", {
  r1 <- fit_2$round == 1
  expect_true(all(fit_2$w[r1, "Conversian2"] == 0))
  expect_true(all(fit_2$w[!r1, "Conversian1"] == 0))
  # Round-1 probabilities are those of the first fit for dropped respondents.
  expect_equal(unname(fit_2$w[r1, "Conversian1"]),
               unname(fit_2$fits[[1]]$w[r1, "Conversian"]))
  # Round-2 probabilities are those of the second fit for the rest.
  expect_equal(unname(fit_2$w[!r1, c("Downsian", "Conversian2", "Inattentive")]),
               unname(fit_2$fits[[2]]$w))
})

test_that("ideal points come from the first round", {
  expect_length(fit_2$x, fit_2$n)
  expect_identical(names(fit_2$x), rownames(sim_2$y))
  expect_equal(unname(fit_2$x), unname(fit_2$fits[[1]]$x))
  is_down <- sim_2$type == "Downsian"
  expect_gt(stats::cor(fit_2$x[is_down], sim_2$x[is_down]), 0.8)
})

test_that("as.data.frame and print work for mix_irt_multi", {
  df <- as.data.frame(fit_2)
  expect_identical(names(df), c("respondent", "x", "round", "Downsian",
                                "Conversian1", "Conversian2", "Inattentive", "type"))
  expect_equal(nrow(df), fit_2$n)
  expect_identical(df$type, classify(fit_2))
  expect_identical(df$round, fit_2$round)

  expect_output(res <- withVisible(print(fit_2)), "2 Conversian groups")
  expect_false(res$visible)
  expect_output(print(fit_2), "400 respondents, 15 items")
})

test_that("n_conversian = 1 reduces to a single mix_irt fit", {
  sim <- small_sim(seed = 97, n = 200, k = 10)
  m1 <- mix_irt_multi(sim$y, n_conversian = 1, max_iter = 3, n_draws = 200, seed = 97)
  single <- mix_irt(sim$y, max_iter = 3, n_draws = 200, seed = 97)
  expect_length(m1$fits, 1)
  expect_identical(colnames(m1$w), c("Downsian", "Conversian1", "Inattentive"))
  expect_equal(unname(m1$w), unname(single$w))
  expect_true(all(m1$round == 1L))
  expect_output(print(m1), "1 Conversian group (mixirt)", fixed = TRUE)
})

test_that("empty respondents are dropped consistently in mix_irt_multi", {
  sim <- small_sim(seed = 98, n = 150, k = 10)
  y <- sim$y
  y[10, ] <- NA
  expect_message(
    m <- mix_irt_multi(y, n_conversian = 2, max_iter = 3, n_draws = 200, seed = 98),
    "1 respondent(s)", fixed = TRUE
  )
  expect_false(m$kept_rows[10])
  expect_equal(m$n, 149)
  expect_equal(nrow(m$w), 149)
  expect_length(m$round, 149)
  expect_equal(nrow(as.data.frame(m)), 149)
})
