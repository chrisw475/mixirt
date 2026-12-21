# Small internal helpers.

#' Draw from a Dirichlet distribution
#'
#' Replacement for \code{gtools::rdirichlet()}: each row is a draw from
#' Dirichlet(\code{alpha}), obtained by normalizing independent Gamma draws.
#'
#' @param n Number of draws (rows).
#' @param alpha Numeric vector of concentration parameters.
#' @return An \code{n} by \code{length(alpha)} matrix whose rows sum to 1.
#' @keywords internal
#' @noRd
rdirichlet <- function(n, alpha) {
  k <- length(alpha)
  x <- matrix(stats::rgamma(n * k, shape = alpha), ncol = k, byrow = TRUE)
  x / rowSums(x)
}

#' Row-wise softmax on the log scale
#'
#' Turns a matrix of unnormalized log-weights into posterior probabilities
#' without overflow.
#'
#' @param loga Numeric matrix of log-weights.
#' @return Matrix of the same shape whose rows sum to 1.
#' @keywords internal
#' @noRd
softmax_rows <- function(loga) {
  m <- apply(loga, 1, max)
  e <- exp(loga - m)
  e / rowSums(e)
}

#' Row-wise log-sum-exp
#' @keywords internal
#' @noRd
logsumexp_rows <- function(loga) {
  m <- apply(loga, 1, max)
  m + log(rowSums(exp(loga - m)))
}

#' Check that an argument is a single number of at least one
#' @keywords internal
#' @noRd
check_count <- function(value, name) {
  if (!is.numeric(value) || length(value) != 1 || is.na(value) || value < 1) {
    stop("`", name, "` must be a single number of at least 1.", call. = FALSE)
  }
  invisible(TRUE)
}

#' Convert one column of responses to numeric
#'
#' Accepts numeric, logical, character, and factor input. Character values
#' (and factor labels) must parse as numbers; empty strings and \code{"NA"}
#' count as missing. Anything else is an error naming the offending column,
#' instead of the \code{NA}s that a blanket \code{as.numeric()} would
#' silently produce.
#'
#' @param v A vector.
#' @param name Column name used in error messages, or \code{NULL}.
#' @return A numeric vector the length of \code{v}.
#' @keywords internal
#' @noRd
as_response_numeric <- function(v, name = NULL) {
  where <- if (is.null(name)) "" else paste0(" in column `", name, "`")
  if (is.factor(v)) v <- as.character(v)
  if (is.logical(v)) return(as.numeric(v))
  if (is.character(v)) {
    v[!is.na(v) & (v == "" | v == "NA")] <- NA_character_
    out <- suppressWarnings(as.numeric(v))
    bad <- is.na(out) & !is.na(v)
    if (any(bad)) {
      shown <- unique(v[bad])
      shown <- paste0("'", shown[seq_len(min(3, length(shown)))], "'", collapse = ", ")
      stop("`y` has non-numeric responses", where, " (for example ", shown,
           "). Recode responses to 0, 1, or NA before fitting.", call. = FALSE)
    }
    return(out)
  }
  if (is.numeric(v)) return(as.numeric(v))
  stop("`y` has a column of unsupported type", where, ": ", class(v)[1],
       ". Responses must be numeric, logical, character, or factor.",
       call. = FALSE)
}

#' Validate and clean a response matrix
#'
#' Coerces \code{y} to a numeric matrix, checks that every non-missing
#' entry is 0 or 1, drops items that nobody answered, and drops respondents
#' who answered nothing (with a message). Used by [mix_irt()].
#'
#' @param y A matrix or data frame of 0/1 responses.
#' @param min_items Minimum number of usable items required.
#' @param min_rows Minimum number of respondents with responses required.
#' @return A list with the cleaned numeric matrix \code{y}, the logical
#'   vector \code{kept_rows} indexing the original rows that survive, and
#'   the character vector \code{dropped_items} of all-missing item names.
#' @keywords internal
#' @noRd
prepare_responses <- function(y, min_items = 2, min_rows = 2) {
  if (is.data.frame(y)) {
    if (length(y) == 0) stop("`y` has no columns.", call. = FALSE)
    # Convert column by column. as.matrix() on a data frame with mixed
    # column types produces a character matrix in which logicals become
    # "TRUE"/"FALSE" and factors their labels, and a later numeric coercion
    # would silently turn those into NA.
    rn <- if (.row_names_info(y) > 0L) row.names(y) else NULL
    nms <- names(y)
    cols <- lapply(seq_along(y), function(j) as_response_numeric(y[[j]], nms[j]))
    y <- matrix(unlist(cols, use.names = FALSE), nrow = length(cols[[1]]),
                ncol = length(cols), dimnames = list(rn, nms))
  }
  if (!is.matrix(y)) stop("`y` must be a matrix or data frame of 0/1 responses.", call. = FALSE)
  if (is.character(y)) {
    y <- matrix(as_response_numeric(as.vector(y)), nrow(y), ncol(y),
                dimnames = dimnames(y))
  }
  if (!is.numeric(y) && !is.logical(y)) {
    stop("`y` must contain only 0, 1, or NA. Recode responses before fitting.", call. = FALSE)
  }
  storage.mode(y) <- "double"
  vals <- y[!is.na(y)]
  if (length(vals) == 0) stop("`y` contains no non-missing responses.", call. = FALSE)
  if (!all(vals %in% c(0, 1))) {
    stop("`y` must contain only 0, 1, or NA. Recode responses before fitting.", call. = FALSE)
  }
  if (is.null(colnames(y))) colnames(y) <- paste0("item", seq_len(ncol(y)))
  if (is.null(rownames(y))) rownames(y) <- seq_len(nrow(y))

  empty_items <- colSums(!is.na(y)) == 0
  dropped_items <- colnames(y)[empty_items]
  y <- y[, !empty_items, drop = FALSE]
  if (ncol(y) < min_items) {
    stop("At least ", min_items, " items with responses are required; found ", ncol(y), ".", call. = FALSE)
  }
  kept_rows <- rowSums(!is.na(y)) > 0
  if (sum(kept_rows) < min_rows) {
    stop("At least ", min_rows, " respondents with responses are required; found ",
         sum(kept_rows), ".", call. = FALSE)
  }
  if (any(!kept_rows)) {
    message(sum(!kept_rows), " respondent(s) with no responses were dropped.")
  }
  y <- y[kept_rows, , drop = FALSE]
  list(y = y, kept_rows = kept_rows, dropped_items = dropped_items)
}

#' Run code with a temporary RNG seed, restoring the caller's stream
#' @keywords internal
#' @noRd
with_seed <- function(seed, code) {
  if (is.null(seed)) return(code)
  had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old <- if (had_seed) get(".Random.seed", envir = globalenv()) else NULL
  on.exit({
    if (had_seed) assign(".Random.seed", old, envir = globalenv())
    else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE))
      rm(".Random.seed", envir = globalenv())
  }, add = TRUE)
  set.seed(seed)
  code
}

#' A fingerprint of the estimation code
#'
#' A tiny seeded fit whose result changes whenever the estimation code
#' changes in a way that affects estimates. The vignette's slow results are
#' saved with this fingerprint (see \code{data-raw/vignette_results.R}); a
#' test and the vignette compare it with the current value to detect saved
#' results that have gone stale.
#'
#' @return A numeric vector: the three type shares and the mean absolute
#'   ideal point of the probe fit.
#' @keywords internal
#' @noRd
model_fingerprint <- function() {
  sim <- simulate_mixture(n = 200, k = 12, seed = 77)
  f <- suppressMessages(mix_irt(sim$y, max_iter = 3, inner_iter = 10, n_draws = 100, seed = 77))
  c(unname(f$p), mean(abs(f$x)))
}
