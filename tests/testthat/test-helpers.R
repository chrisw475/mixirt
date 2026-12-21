# Tests for the helpers added after the first tests on other surveys:
# dichotomize(), type_shares(), item_profile(), simulate() / check_recovery()
# and the plot methods.

test_that("dichotomize splits at the midpoint and handles the middle category", {
  expect_equal(dichotomize(c(1, 2, 3, 4, NA)), c(0, 0, 1, 1, NA))
  expect_equal(dichotomize(1:7), c(0, 0, 0, 0, 1, 1, 1))
  expect_equal(dichotomize(1:7, middle = "high"), c(0, 0, 0, 1, 1, 1, 1))
  expect_equal(dichotomize(1:7, middle = "na"), c(0, 0, 0, NA, 1, 1, 1))
  # three-point item: top category against the other two
  expect_equal(dichotomize(c(1, 2, 3)), c(0, 0, 1))
})

test_that("dichotomize reverses sides but keeps the midpoint rule", {
  expect_equal(dichotomize(1:4, reverse = TRUE), c(1, 1, 0, 0))
  # low end coded 1; midpoint still scored 0 under middle = 'low'
  expect_equal(dichotomize(1:7, reverse = TRUE), c(1, 1, 1, 0, 0, 0, 0))
  expect_equal(dichotomize(1:7, reverse = TRUE, middle = "na"), c(1, 1, 1, NA, 0, 0, 0))
})

test_that("dichotomize respects range and cut, and works on tables", {
  # nobody chose category 5, so the observed range would put the midpoint at 2.5
  expect_equal(dichotomize(c(1, 2, 3, 4), range = c(1, 5)), c(0, 0, 0, 1))
  expect_equal(dichotomize(c(1, 2, 3, 4), cut = 1), c(0, 1, 1, 1))
  df <- data.frame(a = c(1, 2, 3, 4), b = c(4, 3, 2, 1))
  out <- dichotomize(df, reverse = c(FALSE, TRUE))
  expect_s3_class(out, "data.frame")
  expect_equal(out$a, c(0, 0, 1, 1))
  expect_equal(out$b, c(0, 0, 1, 1))
  m <- as.matrix(df)
  expect_true(is.matrix(dichotomize(m)))
  expect_identical(dimnames(dichotomize(m)), dimnames(m))
  expect_error(dichotomize(factor(c("a", "b"))), "numeric codes")
  expect_error(dichotomize(c(1, 2, 9), range = c(1, 4)), "outside")
  expect_error(dichotomize(df, reverse = c(TRUE, FALSE, TRUE)), "one per item")
  # a dichotomized table is valid input for the model
  expect_true(all(unlist(dichotomize(df)) %in% c(0, 1)))
})

test_that("type_shares matches the fit and handles weights, groups and dropped rows", {
  sim <- small_sim()
  fit <- quick_fit(sim$y)
  ts <- type_shares(fit)
  expect_s3_class(ts, "data.frame")
  expect_named(ts, c("group", "n", "Downsian", "Conversian", "Inattentive"))
  expect_equal(unlist(ts[1, 3:5]), fit$p, tolerance = 1e-12)
  expect_equal(sum(ts[1, 3:5]), 1, tolerance = 1e-12)

  g <- rep(c("a", "b", NA), length.out = nrow(sim$y))
  wt <- seq(0.5, 2, length.out = nrow(sim$y))
  by <- type_shares(fit, weights = wt, by = g)
  expect_equal(by$group, c("All respondents", "a", "b", "(missing)"))
  expect_equal(sum(by$n[-1]), fit$n)
  expect_equal(unname(unlist(by[2, 3:5])),
               unname(apply(fit$w[which(g == "a"), ], 2, weighted.mean, w = wt[which(g == "a")])), tolerance = 1e-12)

  mod <- type_shares(fit, modal = TRUE)
  expect_equal(unname(unlist(mod[1, 3:5])), unname(c(prop.table(table(classify(fit))))), tolerance = 1e-12)

  # a respondent with no answers is dropped by the fit; full-length vectors still line up
  y2 <- sim$y; y2[5, ] <- NA
  fit2 <- suppressMessages(quick_fit(y2))
  wt2 <- rep(1, nrow(y2)); wt2[5] <- 1000
  expect_equal(unlist(type_shares(fit2, weights = wt2)[1, 3:5]), fit2$p, tolerance = 1e-12)
  expect_error(type_shares(fit2, weights = rep(1, 7)), "one entry per row")
  expect_error(type_shares(fit, weights = c(NA, rep(1, nrow(sim$y) - 1))), "missing")

  multi <- mix_irt_multi(sim$y, n_conversian = 2, max_iter = 3, inner_iter = 20, n_draws = 200, seed = 1)
  tm <- type_shares(multi)
  expect_named(tm, c("group", "n", "Downsian", "Conversian1", "Conversian2", "Inattentive"))
  expect_equal(sum(tm[1, 3:6]), 1, tolerance = 1e-12)
})

test_that("item_profile reports item means by type and flags agreeing with everything", {
  sim <- small_sim()
  fit <- quick_fit(sim$y)
  prof <- item_profile(fit, sim$y)
  expect_s3_class(prof, "mix_irt_profile")
  expect_named(prof$items, c("item", "slope", "all", "Downsian", "Conversian", "Inattentive", "gap_Conversian"))
  expect_equal(nrow(prof$items), fit$k)
  expect_equal(prof$items$all, unname(colMeans(sim$y)), tolerance = 1e-12)
  expect_equal(prof$items$gap_Conversian, prof$items$Conversian - prof$items$Downsian)
  expect_null(prof$agreement)
  expect_output(print(prof), "Share answering 1")
  expect_error(item_profile(fit, sim$y[1:50, ]), "does not match")

  # A survey where the Conversian group agrees with every statement: half
  # the items are worded so that agreeing is coded 1, half so that it is
  # coded 0, and Conversians give the agreeing answer 95 percent of the time.
  k <- 20
  key <- rep(c(1, -1), length.out = k)
  sim_a <- simulate_mixture(n = 600, k = k, type_probs = c(0.75, 0.20, 0.05),
                            conversian_probs = ifelse(key == 1, 0.95, 0.05), seed = 3)
  y <- sim_a$y
  fit_a <- quick_fit(y, seed = 3)
  # This test is about the profile arithmetic, not about whether the EM finds
  # the group, so give every respondent their true simulated type.
  fit_a$w[] <- outer(as.character(sim_a$type), colnames(fit_a$w), "==") + 0
  pa <- item_profile(fit_a, y, key = key)
  ag <- pa$agreement
  expect_named(ag, c("type", "n", "agree_coded_1", "agree_coded_0", "agree_both_90"))
  conv <- ag[ag$type == "Conversian", ]
  down <- ag[ag$type == "Downsian", ]
  # the Conversian class agrees with both kinds of statement; Downsians do not
  expect_gt(conv$agree_coded_1, 0.9)
  expect_gt(conv$agree_coded_0, 0.9)
  expect_gt(conv$agree_both_90, 0.5)
  expect_lt(down$agree_both_90, 0.02)
  expect_equal(conv$n, sum(sim_a$type == "Conversian"))
  expect_output(print(pa), "Agreement with statements")
  # a named key in a different order gives the same answer
  named <- setNames(rev(key), rev(colnames(y)))
  expect_equal(item_profile(fit_a, y, key = named)$agreement, ag)
  expect_error(item_profile(fit_a, y, key = c(1, 2)), "one entry per item")
  expect_warning(item_profile(fit_a, y, key = rep(1, k)), "only one direction")
})

test_that("simulate() draws data from the fitted model", {
  sim <- small_sim()
  y <- sim$y; y[cbind(1:30, rep(1:15, 2))] <- NA          # some missing responses
  fit <- quick_fit(y)
  s1 <- simulate(fit, seed = 5, y = y)
  expect_named(s1, c("y", "type", "x"))
  expect_identical(dim(s1$y), dim(y))
  expect_identical(is.na(s1$y), is.na(y), ignore_attr = TRUE)
  expect_true(all(s1$y[!is.na(s1$y)] %in% c(0, 1)))
  expect_identical(levels(s1$type), c("Downsian", "Conversian", "Inattentive"))
  expect_true(all(is.na(s1$x[s1$type != "Downsian"])))
  expect_identical(simulate(fit, seed = 5, y = y), s1)      # reproducible
  expect_false(anyNA(simulate(fit, seed = 5)$y))            # complete without y
  s0 <- simulate(fit, seed = 5, scenario = "all_downsian")
  expect_true(all(s0$type == "Downsian"))
  expect_length(simulate(fit, nsim = 3, seed = 5), 3)
  # the caller's random number stream is left alone
  set.seed(1); a <- runif(1); set.seed(1); invisible(simulate(fit, seed = 9)); b <- runif(1)
  expect_identical(a, b)
})

test_that("check_recovery compares a refit with the simulated truth", {
  sim <- small_sim(n = 400, k = 20)
  fit <- mix_irt(sim$y, max_iter = 8, inner_iter = 20, n_draws = 300, seed = 2)
  chk <- check_recovery(fit, sim$y, seed = 3, max_iter = 8, inner_iter = 20, n_draws = 300)
  expect_s3_class(chk, "mix_irt_check")
  expect_equal(sum(chk$truth), 1); expect_equal(sum(chk$modal), 1)
  expect_gt(chk$agreement, 0.7)
  expect_true(is.na(chk$spurious))
  expect_equal(unname(rowSums(chk$confusion)), rep(1, nrow(chk$confusion)))
  expect_output(print(chk), "classified correctly")

  null <- check_recovery(fit, sim$y, scenario = "all_downsian", seed = 3, max_iter = 8, inner_iter = 20, n_draws = 300)
  expect_equal(unname(null$truth[["Downsian"]]), 1)
  expect_true(null$spurious >= 0 && null$spurious <= 1)
  expect_equal(null$spurious, 1 - null$agreement)
  expect_output(print(null), "although none exist")

  two <- check_recovery(fit, sim$y, n_conversian = 2, seed = 3, max_iter = 5, inner_iter = 20, n_draws = 300)
  expect_s3_class(two$refit, "mix_irt_multi")
  expect_true(two$spurious >= 0 && two$spurious <= 1)
  expect_output(print(two), "second or later Conversian group")
  expect_error(check_recovery(fit, sim$y, anchor = sim$x), "anchor")
})

test_that("plot methods draw without error and return the curves", {
  sim <- small_sim()
  fit <- quick_fit(sim$y)
  grDevices::pdf(NULL); on.exit(grDevices::dev.off(), add = TRUE)
  out <- plot(fit)
  expect_named(out, c("density", "types"))
  expect_named(out$types, c("x", "Downsian", "Conversian", "Inattentive"))
  rs <- rowSums(out$types[, -1])
  expect_equal(rs[!is.na(rs)], rep(1, sum(!is.na(rs))), tolerance = 1e-8)
  expect_silent(plot(fit, which = "density", weights = runif(nrow(sim$y))))
  expect_silent(plot(fit, which = "types", xlim = c(-2, 2), legend = FALSE))
  # plotting must not leave the graphics layout changed
  before <- graphics::par("mfrow"); plot(fit); expect_identical(graphics::par("mfrow"), before)
  multi <- mix_irt_multi(sim$y, n_conversian = 2, max_iter = 3, inner_iter = 20, n_draws = 200, seed = 1)
  om <- plot(multi, which = "types")
  expect_named(om$types, c("x", "Downsian", "Conversian1", "Conversian2", "Inattentive"))
})
