#' Fit the mixture IRT model
#'
#' Classifies survey respondents as Downsian, Conversian, or inattentive
#' and estimates a one-dimensional ideal point for each, using the EM
#' algorithm of Fowler et al. (2023). See the package overview
#' ([mixirt-package]) for the three response models.
#'
#' Each outer iteration (1) refits the IRT model with respondents weighted
#' by their current probability of being Downsian, (2) re-estimates the
#' Conversian item probabilities with respondents weighted by their
#' probability of being Conversian, (3) approximates each respondent's
#' marginal IRT likelihood by averaging over \code{n_draws} ideal points
#' drawn from the current Downsian population, and (4) updates the
#' posterior type probabilities and the mixing proportions.
#'
#' The ideal-point scale and sign are not identified by the likelihood.
#' By default ideal points are standardized to mean 0 and standard
#' deviation 1 across all respondents, with item parameters adjusted so
#' fitted probabilities are unchanged. The sign is fixed only if you supply
#' \code{anchor}, a variable that should be positively correlated with the
#' ideal point (for example party identification coded from Democrat to
#' Republican); otherwise the sign is whatever the SVD returns.
#'
#' The model takes the strongest pattern in the responses to be the
#' ideological dimension. If a large block of respondents gives nearly
#' identical answers for some other reason, for example by agreeing with
#' every statement, the dimension can latch onto that block instead, and
#' respondents with ordinary ideological views are then labeled
#' Conversian. Starting from a different `seed` does not cure this. Check
#' that the ideal points line up with something you trust, such as party
#' identification, before interpreting the types, and look at
#' [item_profile()] to see what the Conversian class contains.
#'
#' @param y A matrix or data frame of item responses coded 0/1, with
#'   respondents in rows and items in columns. \code{NA} marks a missing
#'   response. Data frame columns may be numeric, logical, character
#'   (\code{"0"}/\code{"1"}; empty strings and \code{"NA"} count as
#'   missing), or factors with levels \code{"0"}/\code{"1"}; anything else
#'   is an error. Row names are carried through to the results as the
#'   respondent identifier, so set them to your id variable before fitting.
#'   Items nobody answered are dropped; respondents who answered nothing are
#'   dropped with a message. At least two items and two respondents with
#'   responses are required.
#' @param max_iter Maximum number of EM iterations. The original paper used
#'   30.
#' @param inner_iter IRT majorization iterations per EM step. The original
#'   paper used 40.
#' @param tol Convergence tolerance on the largest change in the mixing
#'   proportions between EM iterations. The default \code{0} runs all
#'   \code{max_iter} iterations, matching the original code.
#' @param n_draws Number of ideal-point draws used to approximate the
#'   marginal IRT likelihood.
#' @param prior Dirichlet concentration used to draw the random starting
#'   type probabilities. The default favors the Downsian type, as in the
#'   original code.
#' @param seed Optional integer. When supplied the fit is reproducible; the
#'   caller's random number stream is restored afterwards.
#' @param anchor Optional numeric vector, one entry per row of \code{y},
#'   used only to orient the ideal-point sign (see Details). A factor or
#'   logical vector is converted with \code{as.numeric()}. \code{NA} is
#'   allowed; at least three non-missing values are needed, otherwise the
#'   sign is left as is with a warning.
#' @param standardize Standardize ideal points to mean 0, sd 1? Default
#'   \code{TRUE}.
#' @param verbose Print the mixing proportions after each iteration?
#'
#' @return An object of class \code{"mix_irt"}: a list with
#'   \describe{
#'     \item{x}{numeric vector of ideal points (one per retained respondent).}
#'     \item{w}{numeric matrix of posterior type probabilities with columns
#'       \code{Downsian}, \code{Conversian}, \code{Inattentive}.}
#'     \item{p}{the estimated mixing proportions (column means of \code{w}).}
#'     \item{items}{data frame of item parameters: \code{intercept},
#'       \code{slope}, and the Conversian response probability
#'       \code{conversian_prob}.}
#'     \item{loglik}{the mixture log-likelihood at each EM iteration.}
#'     \item{iterations, converged}{number of EM iterations run and whether
#'       the \code{tol} criterion was met.}
#'     \item{n, k}{numbers of respondents and items used.}
#'     \item{kept_rows}{logical vector, named by the input row names,
#'       marking which rows of the input were retained.}
#'     \item{dropped_items}{names of items with no responses.}
#'     \item{standardized}{logical: were the ideal points standardized?}
#'     \item{call}{the matched call.}
#'   }
#'   Use [classify()] for modal types, [as.data.frame()] for a
#'   respondent-level table, and [coef()] for item parameters. [type_shares()]
#'   gives weighted shares overall and by group, [item_profile()] shows what
#'   each type looks like item by item, `plot()` draws the standard
#'   figures, and [check_recovery()] tests how far the classifications can
#'   be trusted for a survey of this length.
#'
#' @references
#' Fowler, A., Hill, S. J., Lewis, J. B., Tausanovitch, C., Vavreck, L., and
#' Warshaw, C. (2023). "Moderates." *American Political Science Review*
#' 117(2): 643-660. \doi{10.1017/S0003055422000818}.
#'
#' @examples
#' sim <- simulate_mixture(n = 500, k = 20, seed = 1)
#' fit <- mix_irt(sim$y, max_iter = 10, seed = 1, anchor = sim$x)
#' fit
#' table(truth = sim$type, estimated = classify(fit))
#'
#' @seealso [mix_irt_multi()] for the second-Conversian-group extension,
#'   [dichotomize()] to prepare ordinal items, [simulate_mixture()],
#'   [cces2010_module].
#' @export
mix_irt <- function(y, max_iter = 30, inner_iter = 40, tol = 0,
                    n_draws = 1000, prior = c(5, 1, 1), seed = NULL,
                    anchor = NULL, standardize = TRUE, verbose = FALSE) {
  cl <- match.call()
  # Argument checks. Each gives a specific message instead of letting a bad
  # value surface as an obscure error deep inside the EM loop.
  check_count(max_iter, "max_iter")
  check_count(inner_iter, "inner_iter")
  check_count(n_draws, "n_draws")
  if (!is.numeric(tol) || length(tol) != 1 || is.na(tol) || tol < 0) {
    stop("`tol` must be a single non-negative number.", call. = FALSE)
  }
  if (!is.numeric(prior) || length(prior) != 3 || anyNA(prior) || any(prior <= 0)) {
    stop("`prior` must be three positive Dirichlet concentration parameters, ",
         "one per type (Downsian, Conversian, Inattentive).", call. = FALSE)
  }
  if (!is.null(anchor)) {
    if (length(anchor) != NROW(y)) {
      stop("`anchor` must have one entry per row of `y`.", call. = FALSE)
    }
    # Party identification is often stored as a factor; use its codes.
    if (is.factor(anchor) || is.logical(anchor)) anchor <- as.numeric(anchor)
    if (!is.numeric(anchor)) {
      stop("`anchor` must be a numeric, factor, or logical vector.", call. = FALSE)
    }
  }
  prep <- prepare_responses(y)
  y <- prep$y
  n <- nrow(y)
  k <- ncol(y)

  fit <- with_seed(seed, {
    w <- rdirichlet(n, alpha = prior)
    p <- colMeans(w)
    r <- NULL
    loglik <- numeric(0)
    converged <- FALSE
    inatt_lk <- inattentive_loglik(y)
    for (it in seq_len(max_iter)) {
      # The IRT step weights respondents by w[, 1]; if every Downsian
      # probability has collapsed to zero there is nothing left to fit.
      if (sum(w[, 1]) <= 0) {
        stop("The Downsian share collapsed to zero at EM iteration ", it - 1,
             ": no respondent has positive posterior probability of being ",
             "Downsian, so the IRT model cannot be refit. Check that the items ",
             "are coded consistently, or try another `seed` or `prior`.",
             call. = FALSE)
      }
      r <- irt_qm(y, w = w[, 1], iters = inner_iter, starts = r)
      conv <- conversian_loglik(y, w[, 2])
      x_draws <- sample(r$x, size = n_draws, prob = w[, 1], replace = TRUE)
      irt_lk <- irt_marg_lik(y, x_draws, r$a, r$b)
      loga <- cbind(log(p[1]) + irt_lk,
                    log(p[2]) + conv$lk,
                    log(p[3]) + inatt_lk)
      w <- softmax_rows(loga)
      loglik[it] <- sum(logsumexp_rows(loga))
      p_new <- colMeans(w)
      delta <- max(abs(p_new - p))
      p <- p_new
      if (verbose) {
        message(sprintf("iteration %2d  loglik %.2f  p = (%.3f, %.3f, %.3f)",
                        it, loglik[it], p[1], p[2], p[3]))
      }
      if (it > 1 && delta < tol) {
        converged <- TRUE
        break
      }
    }
    list(r = r, w = w, p = p, conv = conv, loglik = loglik,
         iterations = it, converged = converged)
  })

  x <- fit$r$x
  a <- fit$r$a
  b <- fit$r$b
  if (standardize) {
    m <- mean(x)
    s <- stats::sd(x)
    x <- (x - m) / s
    a <- a + b * m
    b <- b * s
  }
  if (!is.null(anchor)) {
    anchor <- anchor[prep$kept_rows]
    ok <- is.finite(anchor) & is.finite(x)
    if (sum(ok) < 3) {
      warning("`anchor` has fewer than 3 non-missing values; the sign of the ",
              "ideal points was not oriented.", call. = FALSE)
    } else {
      # cor() warns and returns NA when the anchor is constant.
      rho <- suppressWarnings(stats::cor(anchor[ok], x[ok]))
      if (!is.finite(rho)) {
        warning("`anchor` is constant; the sign of the ideal points was not ",
                "oriented.", call. = FALSE)
      } else if (rho < 0) {
        x <- -x
        b <- -b
      }
    }
  }

  w <- fit$w
  dimnames(w) <- list(rownames(y), c("Downsian", "Conversian", "Inattentive"))
  names(x) <- rownames(y)
  p <- fit$p
  names(p) <- colnames(w)
  items <- data.frame(item = colnames(y), intercept = a, slope = b,
                      conversian_prob = as.numeric(fit$conv$ivp),
                      stringsAsFactors = FALSE)
  rownames(items) <- NULL

  structure(list(x = x, w = w, p = p, items = items,
                 loglik = fit$loglik, iterations = fit$iterations,
                 converged = fit$converged, n = n, k = k,
                 kept_rows = prep$kept_rows,
                 dropped_items = prep$dropped_items,
                 standardized = standardize, call = cl),
            class = "mix_irt")
}

#' Fit the mixture model with additional Conversian groups
#'
#' Implements the extension used in the reply to Broockman and Lauderdale:
#' after fitting [mix_irt()], respondents whose modal type is Conversian are
#' removed and the model is fit again on the remaining respondents, which
#' can reveal a second, differently-patterned Conversian group. Repeating
#' the step gives further groups.
#'
#' A later round always finds some Conversians, because it looks for the
#' response pattern that best separates a subset of the remaining
#' respondents. With short item batteries that subset can be large even
#' when no second group exists: on one survey with about 34 items per
#' respondent, a second round labeled 12 percent of respondents in data
#' simulated with a single Conversian group. Before interpreting a second
#' group, compare its size with [check_recovery()] run with
#' `n_conversian = 2`.
#'
#' @inheritParams mix_irt
#' @param n_conversian Number of Conversian groups, i.e. the number of
#'   fitting rounds. \code{2} reproduces the reply paper.
#' @param ... Further arguments passed to [mix_irt()] (for example
#'   \code{max_iter}, \code{seed}, \code{anchor}).
#'
#' @return An object of class \code{"mix_irt_multi"}: a list with
#'   \describe{
#'     \item{fits}{the \code{"mix_irt"} fit from each round. Each round's
#'       own \code{kept_rows} refers to the respondents that round was fit
#'       to, not to the rows of \code{y}; match rounds to your data by
#'       row name.}
#'     \item{w}{posterior type probabilities with one column per type:
#'       \code{Downsian}, \code{Conversian1}, ..., \code{Inattentive}. Each
#'       respondent's probabilities come from the last round in which they
#'       were included; Conversian mass is assigned to that round's group.}
#'     \item{x}{ideal points from the first round (all respondents).}
#'     \item{round}{integer vector: the last round each respondent was in.}
#'     \item{p}{column means of \code{w}.}
#'     \item{n, k, kept_rows, call}{as in [mix_irt()].}
#'   }
#'
#' @examples
#' sim <- simulate_mixture(n = 500, k = 20, seed = 2)
#' fit2 <- mix_irt_multi(sim$y, n_conversian = 2, max_iter = 10, seed = 2)
#' fit2
#' table(classify(fit2))
#' @seealso [mix_irt()]
#' @export
mix_irt_multi <- function(y, n_conversian = 2, ...) {
  cl <- match.call()
  if (n_conversian < 1) stop("`n_conversian` must be at least 1.", call. = FALSE)
  prep <- prepare_responses(y)
  y <- prep$y
  dots <- list(...)
  if (!is.null(dots$anchor)) dots$anchor <- dots$anchor[prep$kept_rows]
  n <- nrow(y)

  fits <- vector("list", n_conversian)
  active <- rep(TRUE, n)          # respondents still in the sample
  round_of <- rep(NA_integer_, n) # last round each respondent was fit in
  w_all <- matrix(0, n, n_conversian + 2,
                  dimnames = list(rownames(y),
                                  c("Downsian", paste0("Conversian", seq_len(n_conversian)),
                                    "Inattentive")))
  for (r in seq_len(n_conversian)) {
    args <- c(list(y = y[active, , drop = FALSE]), dots)
    if (!is.null(args$anchor)) args$anchor <- args$anchor[active]
    fits[[r]] <- do.call(mix_irt, args)
    fit <- fits[[r]]
    idx <- which(active)[fit$kept_rows]
    round_of[idx] <- r
    w_all[idx, ] <- 0
    w_all[idx, "Downsian"] <- fit$w[, "Downsian"]
    w_all[idx, paste0("Conversian", r)] <- fit$w[, "Conversian"]
    w_all[idx, "Inattentive"] <- fit$w[, "Inattentive"]
    is_conv <- classify(fit) == "Conversian"
    active[idx[is_conv]] <- FALSE
    if (r < n_conversian && sum(active) < 2) {
      warning("Fewer than two respondents remain after round ", r,
              "; stopping early.", call. = FALSE)
      fits <- fits[seq_len(r)]
      w_all <- w_all[, c("Downsian", paste0("Conversian", seq_len(r)), "Inattentive")]
      break
    }
  }
  x <- rep(NA_real_, n)
  names(x) <- rownames(y)
  x[fits[[1]]$kept_rows] <- fits[[1]]$x

  structure(list(fits = fits, w = w_all, x = x, round = round_of,
                 p = colMeans(w_all), n = n, k = ncol(y),
                 kept_rows = prep$kept_rows, call = cl),
            class = "mix_irt_multi")
}
