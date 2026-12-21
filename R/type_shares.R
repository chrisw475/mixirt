# Internal: line a respondent-level vector up with the respondents a fit kept.
# Accepts a vector with one entry per row of the original input (it is cut
# down by `kept_rows`) or one entry per retained respondent.
align_to_fit <- function(v, fit, name) {
  if (is.null(v)) return(NULL)
  n <- nrow(fit$w)
  if (length(v) == length(fit$kept_rows)) return(v[fit$kept_rows])
  if (length(v) == n) return(v)
  stop("`", name, "` must have one entry per row of the data the model was ",
       "fit to (", length(fit$kept_rows), "), or one per retained respondent (",
       n, "); it has ", length(v), ".", call. = FALSE)
}

#' Type shares, optionally weighted and by group
#'
#' Summarizes how the respondents divide across the types: the mean
#' posterior probability of each type, overall and within groups, using
#' survey weights when supplied. These are the shares reported in the type
#' tables of Fowler et al. (2023) and the reply.
#'
#' @param fit A `"mix_irt"` or `"mix_irt_multi"` fit.
#' @param weights Optional survey weights. Give one per row of the data the
#'   model was fit to; rows the model dropped are skipped automatically.
#' @param by Optional grouping variable, aligned the same way as `weights`,
#'   for example party identification or survey wave. Respondents with a
#'   missing group are reported in a `(missing)` row.
#' @param modal If `TRUE`, report the share of respondents whose most likely
#'   type is each type instead of mean posterior probabilities.
#'
#' @return A data frame with one row for all respondents and, if `by` is
#'   given, one row per group: `group`, `n` (unweighted count), and one
#'   column per type.
#'
#' @examples
#' sim <- simulate_mixture(n = 400, k = 20, seed = 6)
#' fit <- mix_irt(sim$y, max_iter = 8, seed = 6)
#' type_shares(fit)
#'
#' # by a grouping variable, with weights
#' region <- rep(c("north", "south"), length.out = 400)
#' wt <- runif(400, 0.5, 2)
#' type_shares(fit, weights = wt, by = region)
#' @seealso [classify()], [item_profile()]
#' @export
type_shares <- function(fit, weights = NULL, by = NULL, modal = FALSE) {
  if (!inherits(fit, c("mix_irt", "mix_irt_multi"))) {
    stop("`fit` must come from mix_irt() or mix_irt_multi().", call. = FALSE)
  }
  w <- fit$w
  n <- nrow(w)
  if (modal) {
    lev <- colnames(w)
    w <- outer(as.character(classify(fit)), lev, "==") + 0
    colnames(w) <- lev
  }
  wt <- align_to_fit(weights, fit, "weights")
  if (is.null(wt)) wt <- rep(1, n)
  if (!is.numeric(wt) || anyNA(wt) || any(wt < 0)) {
    stop("`weights` must be non-negative numbers with no missing values; ",
         "replace missing weights before calling.", call. = FALSE)
  }
  share <- function(rows) {
    if (sum(wt[rows]) <= 0) return(rep(NA_real_, ncol(w)))
    colSums(w[rows, , drop = FALSE] * wt[rows]) / sum(wt[rows])
  }
  out <- data.frame(group = "All respondents", n = n, t(share(seq_len(n))),
                    stringsAsFactors = FALSE, check.names = FALSE)
  g <- align_to_fit(by, fit, "by")
  if (!is.null(g)) {
    g <- as.character(g)
    g[is.na(g)] <- "(missing)"
    lev <- unique(c(sort(setdiff(unique(g), "(missing)")), intersect("(missing)", g)))
    rows <- lapply(lev, function(l) {
      idx <- which(g == l)
      data.frame(group = l, n = length(idx), t(share(idx)),
                 stringsAsFactors = FALSE, check.names = FALSE)
    })
    out <- rbind(out, do.call(rbind, rows))
  }
  rownames(out) <- NULL
  out
}
