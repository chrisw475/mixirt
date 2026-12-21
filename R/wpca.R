#' Weighted principal components via the SVD
#'
#' A minimal re-implementation of \code{wpca()} from the aroma.light
#' package, keeping only what the IRT step needs: column centering with
#' observation weights, followed by a singular value decomposition of the
#' row-weighted matrix.
#'
#' Rows of \code{x} are observations. With weights \code{w} (normalized to
#' sum to one), the weighted mean of each column is removed and the SVD is
#' taken of \code{sqrt(w) * x}. The returned scores are the centered
#' (unweighted) data projected onto the right singular vectors, which equals
#' \code{u \%*\% diag(d) / sqrt(w)} but stays finite when a weight is zero.
#'
#' @param x Numeric matrix, observations in rows.
#' @param w Optional non-negative weights, one per row, at least one of them
#'   positive. \code{NULL} gives an ordinary (unweighted) PCA.
#' @param center Subtract the (weighted) column means first? Default
#'   \code{TRUE}.
#' @return A list with \code{pc} (scores, one row per observation),
#'   \code{d} (singular values), \code{vt} (right singular vectors, one row
#'   per component), and \code{xMean} (the column means that were removed).
#' @keywords internal
#' @noRd
wpca <- function(x, w = NULL, center = TRUE) {
  x <- as.matrix(x)
  n <- nrow(x)
  k <- ncol(x)
  if (!is.null(w)) {
    w <- rep(w, length.out = n)
    if (anyNA(w)) stop("weights contain missing values", call. = FALSE)
    if (any(w < 0)) stop("weights must be non-negative", call. = FALSE)
    if (sum(w) <= 0) stop("weights must include at least one positive value", call. = FALSE)
    w <- w / sum(w)
  }
  if (center) {
    xMean <- if (is.null(w)) colMeans(x) else as.vector(w %*% x)
    x <- sweep(x, 2, xMean, "-")
  } else {
    xMean <- rep(0, k)
  }
  xw <- if (is.null(w)) x else sqrt(w) * x
  s <- La.svd(xw)
  # Scores of the *unweighted* centered data on the weighted components.
  pc <- x %*% t(s$vt)
  list(pc = pc, d = s$d, vt = s$vt, xMean = xMean)
}
