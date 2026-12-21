#' Simulate responses from a fitted mixture model
#'
#' Draws a new response matrix for the same respondents and items, using the
#' fitted item parameters, ideal points and type probabilities. This is the
#' building block of [check_recovery()], and is useful on its own for
#' parametric bootstraps.
#'
#' @param object A `"mix_irt"` fit.
#' @param nsim Number of data sets to simulate.
#' @param seed Optional integer for reproducibility. The caller's random
#'   number stream is restored afterwards.
#' @param y Optional: the response data the model was fit to. If given, its
#'   pattern of missing responses is copied, so each simulated respondent
#'   answers the same items as the real one. Without it the simulated data
#'   are complete.
#' @param scenario `"fitted"` draws each respondent's type from their
#'   posterior type probabilities, so the simulated population has the
#'   fitted mix of Downsians, Conversians and inattentives.
#'   `"all_downsian"` makes every respondent a Downsian who answers from the
#'   item response model at their estimated ideal point, which gives a world
#'   with no Conversians or inattentives at all.
#' @param ... Unused.
#'
#' @return For `nsim = 1`, a list with the simulated 0/1 matrix `y`, the
#'   factor `type` of true simulated types, and `x`, the ideal points used
#'   (`NA` for respondents simulated as Conversian or inattentive). For
#'   `nsim > 1`, a list of such lists.
#'
#' @examples
#' sim <- simulate_mixture(n = 300, k = 15, seed = 1)
#' fit <- mix_irt(sim$y, max_iter = 5, seed = 1)
#' new <- simulate(fit, seed = 2)
#' dim(new$y)
#' table(new$type)
#' @seealso [check_recovery()], [simulate_mixture()]
#' @importFrom stats simulate
#' @export
simulate.mix_irt <- function(object, nsim = 1, seed = NULL, y = NULL,
                             scenario = c("fitted", "all_downsian"), ...) {
  scenario <- match.arg(scenario)
  check_count(nsim, "nsim")
  observed <- if (is.null(y)) NULL else !is.na(responses_for_fit(object, y))
  n <- object$n
  k <- object$k
  it <- object$items
  lev <- c("Downsian", "Conversian", "Inattentive")
  one <- function() {
    if (scenario == "fitted") {
      # one draw per respondent from their posterior over the three types
      u <- stats::runif(n)
      type <- 1L + (u > object$w[, 1]) + (u > object$w[, 1] + object$w[, 2])
    } else {
      type <- rep(1L, n)
    }
    P <- matrix(0.5, n, k)                                   # inattentive: coin flips
    conv <- which(type == 2L)
    if (length(conv)) P[conv, ] <- matrix(it$conversian_prob, length(conv), k, byrow = TRUE)
    down <- which(type == 1L)
    if (length(down)) {
      P[down, ] <- stats::plogis(outer(object$x[down], it$slope) +
                                   matrix(it$intercept, length(down), k, byrow = TRUE))
    }
    ysim <- (matrix(stats::runif(n * k), n, k) < P) + 0
    if (!is.null(observed)) ysim[!observed] <- NA
    dimnames(ysim) <- list(names(object$x), it$item)
    x <- as.numeric(object$x)
    x[type != 1L] <- NA_real_
    list(y = ysim, type = factor(lev[type], levels = lev), x = x)
  }
  out <- with_seed(seed, replicate(nsim, one(), simplify = FALSE))
  if (nsim == 1) out[[1]] else out
}

#' Check how well the model recovers types on data like yours
#'
#' Simulates a data set from a fitted model, refits the model to it, and
#' compares the recovered types with the simulated truth. Because the
#' simulated data keep your respondents, items and (if `y` is supplied)
#' missing-data pattern, the result says how far the classifications can be
#' trusted for a survey of this size and length.
#'
#' Three questions it answers:
#'
#' * `scenario = "fitted"`: if the fitted model were exactly right, how
#'   many respondents would be classified correctly, and would the type
#'   shares be recovered?
#' * `scenario = "all_downsian"`: if every respondent were a Downsian, how
#'   many would the model still label Conversian or inattentive? With short
#'   item batteries this share can be far from zero, because noisy answers
#'   from centrist Downsians resemble a Conversian pattern. Treat it as the
#'   share of Conversians the model can produce from nothing.
#' * `n_conversian = 2` (or more) with `scenario = "fitted"`: the simulated
#'   data contain exactly one Conversian group, so any respondents placed
#'   in a second group by [mix_irt_multi()] were put there by the
#'   procedure. Compare that share with the size of the second group in the
#'   real data before interpreting it.
#'
#' Each call is one simulated draw. Repeat with different seeds to see how
#' much the figures move.
#'
#' @param fit A `"mix_irt"` fit (for a `"mix_irt_multi"` fit, its first
#'   round is used).
#' @param y Optional: the response data the model was fit to, so that the
#'   simulated data copy its missing responses. Recommended whenever
#'   respondents skipped or were not asked some items.
#' @param scenario `"fitted"` or `"all_downsian"`; see [simulate.mix_irt()].
#' @param n_conversian Number of Conversian groups to fit to the simulated
#'   data. `1` refits with [mix_irt()], larger values with
#'   [mix_irt_multi()].
#' @param seed Optional integer for reproducibility.
#' @param ... Settings for the refit, passed to [mix_irt()]. Use the ones
#'   the original fit used, for example `max_iter` or `n_draws`. Do not
#'   pass `anchor`; the sign of the ideal points does not matter here.
#'
#' @return An object of class `"mix_irt_check"`: a list with `scenario`,
#'   `n_conversian`, `truth` (simulated type shares), `estimated` (mean
#'   posterior shares from the refit), `modal` (shares by modal type),
#'   `confusion` (rows: simulated type; columns: recovered type; row
#'   proportions), `agreement` (share of respondents whose modal type
#'   matches the truth, treating all Conversian groups as one), `spurious`
#'   (the share labeled non-Downsian under `"all_downsian"`, or placed in
#'   a second or later Conversian group when `n_conversian > 1`; otherwise
#'   `NA`), and `refit`.
#'
#' @examples
#' sim <- simulate_mixture(n = 300, k = 15, seed = 3)
#' fit <- mix_irt(sim$y, max_iter = 5, seed = 3)
#'
#' # would the fitted types be recovered?
#' check_recovery(fit, sim$y, seed = 4, max_iter = 5)
#'
#' # how many Conversians appear when everyone is Downsian?
#' check_recovery(fit, sim$y, scenario = "all_downsian", seed = 4, max_iter = 5)
#' @seealso [simulate.mix_irt()], [mix_irt_multi()]
#' @export
check_recovery <- function(fit, y = NULL, scenario = c("fitted", "all_downsian"),
                           n_conversian = 1, seed = NULL, ...) {
  if (inherits(fit, "mix_irt_multi")) fit <- fit$fits[[1]]
  if (!inherits(fit, "mix_irt")) stop("`fit` must come from mix_irt() or mix_irt_multi().", call. = FALSE)
  scenario <- match.arg(scenario)
  check_count(n_conversian, "n_conversian")
  if ("anchor" %in% names(list(...))) {
    stop("Do not pass `anchor` to check_recovery(); the sign of the ideal points does not affect the check.", call. = FALSE)
  }
  sim <- simulate(fit, seed = seed, y = y, scenario = scenario)
  refit_seed <- if (is.null(seed)) NULL else seed + 1L
  refit <- if (n_conversian == 1) {
    suppressMessages(mix_irt(sim$y, seed = refit_seed, ...))
  } else {
    suppressMessages(mix_irt_multi(sim$y, n_conversian = n_conversian, seed = refit_seed, ...))
  }
  truth <- sim$type[refit$kept_rows]
  est <- classify(refit)
  est_simple <- factor(sub("[0-9]+$", "", as.character(est)), levels = levels(truth))
  later <- grepl("^Conversian([2-9]|[1-9][0-9]+)$", as.character(est))
  spurious <- if (scenario == "all_downsian") mean(est_simple != "Downsian")
              else if (n_conversian > 1) mean(later)
              else NA_real_
  structure(list(
    scenario = scenario, n_conversian = n_conversian, n = length(truth), k = ncol(sim$y),
    truth = c(prop.table(table(truth))),
    estimated = refit$p,
    modal = c(prop.table(table(est))),
    confusion = prop.table(table(simulated = truth, recovered = est), 1),
    agreement = mean(est_simple == truth),
    spurious = spurious,
    refit = refit),
    class = "mix_irt_check")
}

#' @rdname check_recovery
#' @param x A `"mix_irt_check"` object.
#' @param digits Number of decimal places.
#' @export
print.mix_irt_check <- function(x, digits = 3, ...) {
  cat("Recovery check (mixirt): simulated from the fitted model, then refit\n")
  cat(sprintf("  %d respondents, %d items; scenario: %s\n", x$n, x$k,
              if (x$scenario == "fitted") "types drawn from the fitted probabilities"
              else "every respondent a Downsian"))
  cat("\nSimulated type shares:\n")
  print(round(x$truth, digits))
  cat("\nRecovered shares (modal type):\n")
  print(round(x$modal, digits))
  cat(sprintf("\nRespondents classified correctly: %.1f%%\n", 100 * x$agreement))
  if (x$scenario == "all_downsian") {
    cat(sprintf("Labeled Conversian or inattentive although none exist: %.1f%%\n", 100 * x$spurious))
  } else if (x$n_conversian > 1) {
    cat(sprintf("Placed in a second or later Conversian group although the simulated data have one: %.1f%%\n",
                100 * x$spurious))
  }
  invisible(x)
}
