# Log-likelihoods of the two non-ideological respondent types.
#
# The mixture has three components:
#   * Downsian:    responses follow a 1-D two-parameter logistic IRT model
#                  (see irt_qm.R and src/irt_marg_lik.cpp);
#   * Conversian:  responses to each item are independent Bernoulli draws
#                  with an item-specific probability shared by all
#                  Conversians (estimated as a weighted mean);
#   * Inattentive: responses are coin flips (probability 0.5 on every item).
#
# These helpers compute per-respondent log-likelihoods for the last two.

#' Safe elementwise a * log(b)
#'
#' Returns 0 where \code{b <= 0} so that a zero probability with a zero
#' response does not produce \code{-Inf * 0 = NaN}. \code{NA} in \code{a}
#' propagates, which is how missing responses are dropped downstream.
#'
#' @param a Numeric vector or matrix (typically 0/1 responses).
#' @param b Numeric vector or matrix of probabilities, recycled to the
#'   length of \code{a}.
#' @return Numeric object the same shape as \code{a}.
#' @keywords internal
#' @noRd
vlog <- function(a, b) {
  # ifelse() takes its length and shape from the test, so recycle `b` to
  # the length of `a` first and restore the shape of `a` afterwards.
  b <- rep_len(b, length(a))
  out <- ifelse(b > 0, a * log(b), 0)
  if (!is.null(dim(a))) dim(out) <- dim(a)
  out
}

#' Conversian component: weighted item probabilities and log-likelihood
#'
#' Estimates the probability of a "1" on each item among Conversians as a
#' \code{w}-weighted mean of the responses, then evaluates each respondent's
#' log-likelihood under independent Bernoulli responses with those
#' probabilities.
#'
#' Boundary case, kept as in the original code on purpose: if every
#' respondent with Conversian weight gave the same answer to an item, its
#' probability is exactly 0 or 1 and \code{vlog()} lets a dissenting
#' response contribute 0 rather than \code{-Inf}, i.e. the item is treated
#' as uninformative for that respondent. Clamping the probabilities away
#' from the boundary (to 1e-12, say) would turn each such dissent into a
#' penalty of about 28 nats; with thousands of items, where the posteriors
#' underflow to exact zeros and the Conversian weight can rest on a handful
#' of respondents for an iteration or two, that penalty traps the EM in a
#' solution whose Conversian component holds only those few respondents (on
#' a simulated 150 x 2000 data set, agreement with the true types falls from
#' 100 to 79 percent). Treating such items as uninformative lets the EM
#' recover. No item reaches the boundary on \code{cces2010_module}.
#'
#' @param y 0/1 response matrix with \code{NA} allowed.
#' @param w Numeric vector of length \code{nrow(y)}: each respondent's
#'   current posterior probability of being Conversian.
#' @return A list with \code{ivp} (item probabilities, length
#'   \code{ncol(y)}) and \code{lk} (per-respondent log-likelihood).
#' @keywords internal
#' @noRd
conversian_loglik <- function(y, w) {
  ivp <- apply(y, 2, stats::weighted.mean, w = w, na.rm = TRUE)
  # weighted.mean() returns NaN for a column with no non-missing responses;
  # such columns carry no information, so give them probability 0.5.
  ivp[!is.finite(ivp)] <- 0.5
  P <- matrix(ivp, nrow(y), ncol(y), byrow = TRUE)
  lk <- rowSums(vlog(y, P) + vlog(1 - y, 1 - P), na.rm = TRUE)
  list(ivp = ivp, lk = lk)
}

#' Inattentive component: log-likelihood of coin-flip responses
#'
#' Each answered item contributes \code{log(0.5)}; missing items contribute
#' nothing.
#'
#' @param y 0/1 response matrix with \code{NA} allowed.
#' @return Numeric vector of per-respondent log-likelihoods.
#' @keywords internal
#' @noRd
inattentive_loglik <- function(y) {
  rowSums(!is.na(y)) * log(0.5)
}
