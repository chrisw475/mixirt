#' Collapse ordinal survey items to 0/1
#'
#' [mix_irt()] needs items coded 0/1, but most surveys ask policy questions
#' on four-, five-, or seven-point scales. `dichotomize()` applies one stated
#' rule to every item: a response above the scale midpoint becomes 1, a
#' response below it becomes 0, and a response exactly at the midpoint (only
#' possible on scales with an odd number of points) is handled by `middle`.
#'
#' With the default `middle = "low"`, a four-point favor/oppose item becomes
#' favor versus oppose, a three-point increase/same/decrease item becomes
#' the top category versus the other two, and a seven-point scale becomes
#' points 5 to 7 versus points 1 to 4. Use `reverse = TRUE` for items whose
#' low end should be coded 1, so that 1 means the same side (say, the
#' liberal answer) on every item. The direction is cosmetic for the fit,
#' which estimates the sign of every item's slope, but a common direction
#' makes the output easier to read.
#'
#' Collapsing discards the intensity of opinion. Check how sensitive the
#' type shares are to `middle` before leaning on them.
#'
#' @param x A numeric vector, or a matrix or data frame of items in columns.
#'   Responses must be numeric codes in which a larger number means more of
#'   the same thing. Recode "don't know" and similar codes to `NA` first.
#' @param middle What to do with a response exactly at the scale midpoint:
#'   `"low"` (the default) scores it 0, `"high"` scores it 1, and `"na"`
#'   treats it as missing. This holds whether or not the item is reversed,
#'   so with `reverse = TRUE` and `middle = "low"` a seven-point scale
#'   becomes points 1 to 3 versus points 4 to 7.
#' @param reverse Logical: code the low end of the scale as 1 instead of the
#'   high end. One value, or one per item.
#' @param range Optional scale endpoints, `c(lowest, highest)`. By default
#'   the smallest and largest observed value of each item are used, which is
#'   wrong if nobody chose an end category. For a matrix or data frame,
#'   give one pair for all items or a two-row matrix with one column per
#'   item.
#' @param cut Optional cut point that replaces the midpoint: responses above
#'   `cut` are scored 1 (before `reverse`). One value, or one per item.
#'
#' @return An object of the same shape as `x` holding 0, 1 and `NA`.
#'
#' @examples
#' # a four-point item: 1 = strongly oppose ... 4 = strongly favor
#' dichotomize(c(1, 2, 3, 4, NA))
#'
#' # a seven-point scale, with the midpoint treated three ways
#' dichotomize(1:7)
#' dichotomize(1:7, middle = "na")
#'
#' # several items at once; the second is worded in the opposite direction
#' items <- data.frame(a = c(1, 2, 3, 4), b = c(4, 3, 2, 1))
#' dichotomize(items, reverse = c(FALSE, TRUE))
#' @seealso [mix_irt()]
#' @export
dichotomize <- function(x, middle = c("low", "high", "na"), reverse = FALSE,
                        range = NULL, cut = NULL) {
  middle <- match.arg(middle)
  one <- function(v, rev, rng, ct, name = NULL) {
    where <- if (is.null(name)) "" else paste0(" (item `", name, "`)")
    if (is.factor(v)) {
      stop("`x` must hold numeric codes", where, "; convert factors with ",
           "as.integer() after checking the order of their levels.", call. = FALSE)
    }
    v <- as.numeric(v)
    if (all(is.na(v))) return(v)
    if (is.null(rng)) rng <- base::range(v, na.rm = TRUE)
    if (length(rng) != 2 || anyNA(rng) || rng[1] >= rng[2]) {
      stop("the scale needs two distinct endpoints", where, ".", call. = FALSE)
    }
    if (any(v < rng[1] | v > rng[2], na.rm = TRUE)) {
      stop("responses fall outside `range`", where, ".", call. = FALSE)
    }
    mid <- if (is.null(ct)) mean(rng) else ct
    out <- ifelse(v > mid, 1, 0)
    if (is.null(ct)) {
      at_mid <- !is.na(v) & v == mid
      out[at_mid] <- switch(middle, low = 0, high = 1, na = NA_real_)
    }
    if (isTRUE(rev)) {
      # reversing swaps the sides; the midpoint keeps the side `middle` gave it
      keep <- if (is.null(ct)) !is.na(v) & v == mid else rep(FALSE, length(v))
      out[!keep] <- 1 - out[!keep]
    }
    out
  }
  if (is.data.frame(x) || is.matrix(x)) {
    k <- ncol(x)
    nms <- colnames(x)
    rev <- rep_len(reverse, k)
    if (!length(reverse) %in% c(1, k)) stop("`reverse` must have one value or one per item.", call. = FALSE)
    cts <- if (is.null(cut)) NULL else {
      if (!length(cut) %in% c(1, k)) stop("`cut` must have one value or one per item.", call. = FALSE)
      rep_len(cut, k)
    }
    rngs <- if (is.null(range)) NULL else {
      r <- if (is.matrix(range)) range else matrix(range, 2, k)
      if (nrow(r) != 2 || ncol(r) != k) stop("`range` must be c(lowest, highest) or a 2-row matrix with one column per item.", call. = FALSE)
      r
    }
    cols <- lapply(seq_len(k), function(j) {
      one(x[, j, drop = TRUE], rev[j], if (is.null(rngs)) NULL else rngs[, j],
          if (is.null(cts)) NULL else cts[j], nms[j])
    })
    if (is.data.frame(x)) {
      out <- as.data.frame(cols, stringsAsFactors = FALSE)
      names(out) <- names(x)
      attr(out, "row.names") <- attr(x, "row.names")
    } else {
      out <- matrix(unlist(cols, use.names = FALSE), nrow(x), k, dimnames = dimnames(x))
    }
    return(out)
  }
  if (length(reverse) != 1) stop("`reverse` must be a single value for a vector.", call. = FALSE)
  one(x, reverse, range, cut)
}
