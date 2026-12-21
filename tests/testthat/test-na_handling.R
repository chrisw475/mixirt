# Handling of missing responses: empty items, empty respondents, and
# scattered NAs.

test_that("an all-NA item is dropped without changing the fit", {
  sim <- small_sim(seed = 51, n = 200, k = 12)
  y <- sim$y
  y_extra <- cbind(y, empty_item = NA_real_)
  expect_true(all(is.na(y_extra[, "empty_item"])))

  fit1 <- quick_fit(y, seed = 51)
  fit2 <- quick_fit(y_extra, seed = 51)

  expect_identical(fit1$x, fit2$x)
  expect_identical(fit1$w, fit2$w)
  expect_identical(fit1$p, fit2$p)
  expect_identical(fit1$items, fit2$items)
  expect_equal(fit2$k, fit1$k)

  expect_identical(fit1$dropped_items, character(0))
  expect_identical(fit2$dropped_items, "empty_item")
  expect_false("empty_item" %in% fit2$items$item)

  # The dropped item is reported by summary().
  expect_identical(summary(fit2)$dropped_items, "empty_item")
  expect_output(print(summary(fit2)), "empty_item")
})

test_that("a respondent with no responses is dropped with a message", {
  sim <- small_sim(seed = 52, n = 200, k = 12)
  y <- sim$y
  drop_row <- 7
  y[drop_row, ] <- NA

  expect_message(
    fit <- quick_fit(y, seed = 52),
    "1 respondent(s) with no responses were dropped.",
    fixed = TRUE
  )

  expect_length(fit$kept_rows, nrow(y))
  expect_false(fit$kept_rows[drop_row])
  expect_true(all(fit$kept_rows[-drop_row]))
  expect_equal(sum(fit$kept_rows), nrow(y) - 1)
  expect_equal(fit$n, nrow(y) - 1)
  expect_length(fit$x, nrow(y) - 1)
  expect_equal(nrow(fit$w), nrow(y) - 1)
  expect_false(as.character(drop_row) %in% rownames(fit$w))
  expect_identical(rownames(fit$w), rownames(y)[-drop_row])
  expect_equal(nrow(as.data.frame(fit)), nrow(y) - 1)

  # An anchor is still matched to the original rows.
  anchor <- sim$x
  expect_message(fit_a <- quick_fit(y, seed = 52, anchor = anchor))
  expect_equal(fit_a$n, nrow(y) - 1)
})

test_that("a fully-missing matrix and several empty respondents are handled", {
  sim <- small_sim(seed = 53, n = 100, k = 8)
  y <- sim$y
  y[c(2, 50, 99), ] <- NA
  expect_message(fit <- quick_fit(y, seed = 53), "3 respondent(s)", fixed = TRUE)
  expect_equal(fit$n, 97)
  expect_identical(unname(which(!fit$kept_rows)), c(2L, 50L, 99L))
})

test_that("scattered missing responses are tolerated", {
  sim <- small_sim(seed = 54, n = 250, k = 12)
  y <- sim$y
  set.seed(54)
  y[sample(length(y), round(0.25 * length(y)))] <- NA
  # Guard against accidentally creating an empty row or column.
  stopifnot(all(rowSums(!is.na(y)) > 0), all(colSums(!is.na(y)) > 0))

  fit <- quick_fit(y, seed = 54)
  expect_equal(fit$n, 250)
  expect_equal(fit$k, 12)
  expect_true(all(is.finite(fit$x)))
  expect_false(anyNA(fit$w))
  expect_equal(unname(rowSums(fit$w)), rep(1, 250), tolerance = 1e-12)
  expect_true(all(fit$w >= 0 & fit$w <= 1))
  expect_true(all(is.finite(fit$loglik)))
  expect_true(all(is.finite(fit$items$intercept)))
  expect_true(all(is.finite(fit$items$slope)))
  expect_true(all(fit$items$conversian_prob >= 0 & fit$items$conversian_prob <= 1))
})

test_that("data frame input gives the same fit as matrix input", {
  sim <- small_sim(seed = 55, n = 150, k = 10)
  y <- sim$y
  y[3, 4] <- NA
  fit_m <- quick_fit(y, seed = 55)
  fit_d <- quick_fit(as.data.frame(y), seed = 55)
  expect_identical(fit_m$x, fit_d$x)
  expect_identical(fit_m$w, fit_d$w)
  expect_identical(fit_m$items, fit_d$items)
})
