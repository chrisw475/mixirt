#' Weighted one-dimensional IRT by quadratic majorization
#'
#' Fits the two-parameter logistic item response model
#' \eqn{P(y_{ij} = 1) = \mathrm{logit}^{-1}(a_j + b_j x_i)} by iterating a
#' weighted principal-components step on "working responses". Each
#' iteration replaces the latent linear predictor with
#' \eqn{\eta + 4 (y - p)}, the majorization update for the logistic
#' log-likelihood, and refits \eqn{a, b, x} by a rank-one weighted PCA.
#' Respondents are weighted by \code{w}, which in the mixture model is each
#' respondent's posterior probability of being Downsian.
#'
#' @param y 0/1 response matrix with \code{NA} allowed.
#' @param w Optional respondent weights (length \code{nrow(y)}).
#' @param iters Number of majorization iterations.
#' @param starts Optional list with \code{x}, \code{a}, \code{b} from a
#'   previous call, used as starting values.
#' @return A list with ideal points \code{x}, item intercepts \code{a},
#'   item slopes \code{b}, per-respondent (weighted) log-likelihood
#'   \code{lk}, the total weighted log-likelihood \code{lt}, and the leading
#'   singular value \code{svd}.
#' @keywords internal
#' @noRd
irt_qm <- function(y, w = NULL, iters = 40, starts = NULL) {
  ndim <- 1
  if (is.null(starts)) {
    z <- ifelse(is.na(y), 0, 4 * (y - 0.5))
  } else {
    aa <- cbind(1, starts$x) %*% rbind(starts$a, starts$b)
    pr <- stats::plogis(aa)
    z <- ifelse(is.na(y), aa, aa + 4 * (y - pr))
  }
  for (i in seq_len(iters)) {
    res <- wpca(z, w = w, center = TRUE)
    a <- res$xMean
    x <- res$pc[, seq_len(ndim)]
    b <- res$vt[seq_len(ndim), ]
    aa <- cbind(1, x) %*% rbind(a, b)
    pr <- stats::plogis(aa)
    lk <- vlog(y, pr) + vlog(1 - y, 1 - pr)
    if (!is.null(w)) lk <- w * lk
    lt <- sum(lk[!is.na(y)])
    z <- ifelse(is.na(y), aa, aa + 4 * (y - pr))
  }
  list(x = as.numeric(x), a = as.numeric(a), b = as.numeric(b),
       lk = rowSums(lk, na.rm = TRUE), lt = lt, svd = res$d[seq_len(ndim)])
}
