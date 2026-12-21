# Internal: the cleaned response matrix a fit was estimated on, rebuilt from
# the data the user passes back in, with checks that it is the same data.
responses_for_fit <- function(fit, y) {
  prep <- suppressMessages(prepare_responses(y))
  yy <- prep$y
  items <- if (inherits(fit, "mix_irt_multi")) fit$fits[[1]]$items$item else fit$items$item
  if (nrow(yy) != nrow(fit$w) || ncol(yy) != length(items) || !identical(colnames(yy), items)) {
    stop("`y` does not match the data the model was fit to: expected ",
         nrow(fit$w), " respondents and ", length(items), " items after ",
         "dropping empty rows and columns, found ", nrow(yy), " and ", ncol(yy),
         ". Pass the same matrix or data frame that was given to the fitting function.",
         call. = FALSE)
  }
  yy
}

#' Item-by-item profile of the respondent types
#'
#' Shows how each type answers each item, so you can see what the model's
#' Conversian class is made of. For every item it reports the share of
#' respondents answering 1 among all respondents and within each modal
#' type, next to the item's slope on the ideological dimension, and the gap
#' between Conversians and Downsians.
#'
#' The Conversian class is defined only by having its own response
#' probability on every item, so its content differs from survey to survey.
#' It can hold respondents with an unusual bundle of positions. It can also
#' hold a response style. If most items are worded so that agreeing is the
#' same ideological side, respondents who agree with nearly everything fit
#' the Conversian class well. Supply `key` to check for this: the function
#' then reports how often each type agrees with statements, separately for
#' items where agreeing is coded 1 and items where agreeing is coded 0. A
#' type that agrees at a high rate in both sets is answering by format, not
#' by content.
#'
#' @param fit A `"mix_irt"` or `"mix_irt_multi"` fit.
#' @param y The response matrix or data frame the model was fit to.
#' @param key Optional vector with one entry per column of `y` (or named by
#'   item) describing agree/disagree items: `1` if a response of 1 means
#'   the respondent agreed with or favored the statement, `-1` if a
#'   response of 0 means that, and `0` or `NA` for items in another format.
#' @param weights Optional survey weights, one per row of `y`.
#'
#' @return An object of class `"mix_irt_profile"`: a list with
#'   \describe{
#'     \item{items}{a data frame with one row per item: `item`, `slope`,
#'       `all` (share answering 1), one column per type with the share
#'       answering 1 among respondents whose modal type it is, and a
#'       `gap_` column per Conversian group (that group minus Downsians).}
#'     \item{agreement}{if `key` was given, a data frame with one row per
#'       type: `n`, the agreement rate on items where agreeing is coded 1
#'       (`agree_coded_1`), on items where agreeing is coded 0
#'       (`agree_coded_0`), and the share of the type's members who agree
#'       with at least 90 percent of both kinds (`agree_both_90`).
#'       Otherwise `NULL`.}
#'   }
#'   Printing shows the items with the largest gaps first.
#'
#' @examples
#' sim <- simulate_mixture(n = 500, k = 20, seed = 8)
#' fit <- mix_irt(sim$y, max_iter = 8, seed = 8)
#' prof <- item_profile(fit, sim$y)
#' prof
#' head(prof$items)
#' @seealso [type_shares()], [coef.mix_irt()]
#' @export
item_profile <- function(fit, y, key = NULL, weights = NULL) {
  if (!inherits(fit, c("mix_irt", "mix_irt_multi"))) {
    stop("`fit` must come from mix_irt() or mix_irt_multi().", call. = FALSE)
  }
  yy <- responses_for_fit(fit, y)
  n <- nrow(yy)
  k <- ncol(yy)
  wt <- align_to_fit(weights, fit, "weights")
  if (is.null(wt)) wt <- rep(1, n)
  if (!is.numeric(wt) || anyNA(wt) || any(wt < 0)) {
    stop("`weights` must be non-negative numbers with no missing values.", call. = FALSE)
  }
  type <- classify(fit)
  types <- levels(type)
  # weighted share answering 1 on each item among the given rows, skipping NA
  item_means <- function(rows) {
    if (!length(rows)) return(rep(NA_real_, k))
    obs <- !is.na(yy[rows, , drop = FALSE])
    num <- colSums(ifelse(obs, yy[rows, , drop = FALSE], 0) * wt[rows])
    den <- colSums(obs * wt[rows])
    ifelse(den > 0, num / den, NA_real_)
  }
  first <- if (inherits(fit, "mix_irt_multi")) fit$fits[[1]] else fit
  items <- data.frame(item = colnames(yy), slope = first$items$slope,
                      all = item_means(seq_len(n)), stringsAsFactors = FALSE)
  for (t in types) items[[t]] <- item_means(which(type == t))
  for (t in grep("^Conversian", types, value = TRUE)) {
    items[[paste0("gap_", t)]] <- items[[t]] - items[["Downsian"]]
  }
  rownames(items) <- NULL

  agreement <- NULL
  if (!is.null(key)) {
    # line `key` up with the items the model kept (empty items were dropped)
    orig <- if (is.null(colnames(y))) paste0("item", seq_len(NCOL(y))) else colnames(y)
    if (!is.null(names(key)) && all(colnames(yy) %in% names(key))) {
      key <- key[colnames(yy)]
    } else if (length(key) == NCOL(y)) {
      key <- key[match(colnames(yy), orig)]
    } else if (length(key) != k) {
      stop("`key` must have one entry per item (", NCOL(y), "), or be named by item.", call. = FALSE)
    }
    key <- as.numeric(key)
    key[is.na(key)] <- 0
    if (!all(key %in% c(-1, 0, 1))) stop("`key` must contain only 1, -1, 0 or NA.", call. = FALSE)
    if (!any(key == 1) || !any(key == -1)) {
      warning("`key` has items of only one direction, so agreeing cannot be ",
              "told apart from holding one side's views.", call. = FALSE)
    }
    agree <- yy
    agree[, key == -1] <- 1 - agree[, key == -1]
    rate <- function(rows, cols) {
      if (!length(rows) || !any(cols)) return(NA_real_)
      a <- agree[rows, cols, drop = FALSE]
      sum(ifelse(is.na(a), 0, a) * wt[rows]) / sum((!is.na(a)) * wt[rows])
    }
    person <- function(cols) if (any(cols)) rowMeans(agree[, cols, drop = FALSE], na.rm = TRUE) else rep(NA_real_, n)
    both <- person(key == 1) >= 0.9 & person(key == -1) >= 0.9
    agreement <- do.call(rbind, lapply(types, function(t) {
      rows <- which(type == t)
      data.frame(type = t, n = length(rows),
                 agree_coded_1 = rate(rows, key == 1), agree_coded_0 = rate(rows, key == -1),
                 agree_both_90 = if (length(rows)) stats::weighted.mean(both[rows], wt[rows], na.rm = TRUE) else NA_real_,
                 stringsAsFactors = FALSE)
    }))
    attr(agreement, "items") <- c(coded_1 = sum(key == 1), coded_0 = sum(key == -1))
  }
  structure(list(items = items, agreement = agreement), class = "mix_irt_profile")
}

#' @rdname item_profile
#' @param x A `"mix_irt_profile"` object.
#' @param n Number of items to print, largest absolute gap first.
#' @param digits Number of decimal places.
#' @param ... Unused.
#' @export
print.mix_irt_profile <- function(x, n = 10, digits = 2, ...) {
  it <- x$items
  gap <- grep("^gap_", names(it), value = TRUE)[1]
  if (!is.na(gap)) it <- it[order(-abs(it[[gap]])), ]
  num <- vapply(it, is.numeric, logical(1))
  it[num] <- lapply(it[num], round, digits)
  cat("Share answering 1, by modal type", if (!is.na(gap)) " (largest Conversian-Downsian gaps first)", "\n", sep = "")
  print(utils::head(it, n), row.names = FALSE)
  if (nrow(it) > n) cat("... ", nrow(it) - n, " more items in $items\n", sep = "")
  if (!is.null(x$agreement)) {
    ag <- x$agreement
    k <- attr(ag, "items")
    cat(sprintf("\nAgreement with statements (%d items where agreeing is coded 1, %d where it is coded 0)\n",
                k[["coded_1"]], k[["coded_0"]]))
    num <- vapply(ag, is.numeric, logical(1)) & names(ag) != "n"
    ag[num] <- lapply(ag[num], round, digits)
    print(ag, row.names = FALSE)
  }
  invisible(x)
}
