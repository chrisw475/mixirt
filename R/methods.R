#' Modal respondent type
#'
#' Assigns each respondent the type with the highest posterior probability.
#'
#' @param object A \code{"mix_irt"} or \code{"mix_irt_multi"} fit.
#' @param ... Unused.
#' @return A factor with one entry per retained respondent. Levels are
#'   \code{Downsian}, \code{Conversian}, \code{Inattentive} for a
#'   \code{"mix_irt"} fit, and \code{Downsian}, \code{Conversian1}, ...,
#'   \code{Inattentive} for a \code{"mix_irt_multi"} fit.
#' @examples
#' sim <- simulate_mixture(n = 300, k = 15, seed = 3)
#' fit <- mix_irt(sim$y, max_iter = 5, seed = 3)
#' table(classify(fit))
#' @export
classify <- function(object, ...) UseMethod("classify")

#' @rdname classify
#' @export
classify.mix_irt <- function(object, ...) {
  lev <- colnames(object$w)
  factor(lev[max.col(object$w, ties.method = "first")], levels = lev)
}

#' @rdname classify
#' @export
classify.mix_irt_multi <- classify.mix_irt

#' Print a mixture IRT fit
#'
#' Shows the numbers of respondents and items, the number of EM iterations
#' (for a \code{"mix_irt"} fit), and the estimated type shares.
#'
#' @param x A \code{"mix_irt"} or \code{"mix_irt_multi"} fit.
#' @param digits Number of decimal places shown for the type shares.
#' @param ... Unused.
#' @return \code{x}, invisibly.
#' @examples
#' sim <- simulate_mixture(n = 200, k = 12, seed = 5)
#' fit <- mix_irt(sim$y, max_iter = 3, seed = 5)
#' print(fit, digits = 2)
#' @export
print.mix_irt <- function(x, digits = 3, ...) {
  cat("Mixture IRT model (mixirt)\n")
  cat(sprintf("  %d respondents, %d items, %d EM iteration%s%s\n",
              x$n, x$k, x$iterations, if (x$iterations == 1) "" else "s",
              if (x$converged) " (converged)" else ""))
  cat("  Estimated type shares:\n")
  print(round(x$p, digits))
  invisible(x)
}

#' @rdname print.mix_irt
#' @export
print.mix_irt_multi <- function(x, digits = 3, ...) {
  cat(sprintf("Mixture IRT model with %d Conversian group%s (mixirt)\n",
              length(x$fits), if (length(x$fits) == 1) "" else "s"))
  cat(sprintf("  %d respondents, %d items\n", x$n, x$k))
  cat("  Estimated type shares:\n")
  print(round(x$p, digits))
  invisible(x)
}

#' Summarize a mixture IRT fit
#'
#' @param object A \code{"mix_irt"} fit.
#' @param x A \code{"summary.mix_irt"} object.
#' @param digits Number of decimal places shown when printing.
#' @param ... Unused.
#' @return A list of class \code{"summary.mix_irt"} with elements \code{n}
#'   and \code{k} (respondents and items), \code{iterations} and
#'   \code{converged}, \code{shares} (the mixing proportions \code{p}),
#'   \code{modal_shares} (the share of respondents whose modal type is each
#'   type), \code{loglik} (the log-likelihood path), \code{downsian_x}
#'   (quantiles of the ideal points among modal Downsians, or \code{NULL} if
#'   there are none), and \code{dropped_items}.
#' @export
summary.mix_irt <- function(object, ...) {
  type <- classify(object)
  downs <- object$x[type == "Downsian"]
  out <- list(
    n = object$n, k = object$k,
    iterations = object$iterations, converged = object$converged,
    shares = object$p,
    modal_shares = prop.table(table(type)),
    loglik = object$loglik,
    downsian_x = if (length(downs)) stats::quantile(downs, c(.05, .25, .5, .75, .95)) else NULL,
    dropped_items = object$dropped_items
  )
  class(out) <- "summary.mix_irt"
  out
}

#' @rdname summary.mix_irt
#' @export
print.summary.mix_irt <- function(x, digits = 3, ...) {
  cat("Mixture IRT model (mixirt)\n")
  cat(sprintf("  %d respondents, %d items\n", x$n, x$k))
  cat(sprintf("  %d EM iterations, final log-likelihood %.1f%s\n",
              x$iterations, x$loglik[length(x$loglik)],
              if (x$converged) " (converged)" else ""))
  cat("\nType shares (mean posterior probability):\n")
  print(round(x$shares, digits))
  cat("\nModal classification:\n")
  print(round(x$modal_shares, digits))
  if (!is.null(x$downsian_x)) {
    cat("\nIdeal points among modal Downsians:\n")
    print(round(x$downsian_x, digits))
  }
  if (length(x$dropped_items)) {
    cat("\nItems dropped (no responses):", paste(x$dropped_items, collapse = ", "), "\n")
  }
  invisible(x)
}

#' Respondent-level results as a data frame
#'
#' @param x A \code{"mix_irt"} or \code{"mix_irt_multi"} fit.
#' @param ... Unused.
#' @return A data frame with one row per retained respondent: the
#'   \code{respondent} id (the row names of the input \code{y}, so set them
#'   to your id variable before fitting), the ideal point \code{x}, one
#'   column per type probability, and the modal \code{type}. For a
#'   \code{"mix_irt_multi"} fit the table also has \code{round}, the last
#'   fitting round each respondent took part in, and \code{x} is the
#'   first-round ideal point.
#' @examples
#' sim <- simulate_mixture(n = 200, k = 15, seed = 4)
#' fit <- mix_irt(sim$y, max_iter = 5, seed = 4)
#' head(as.data.frame(fit))
#' @export
as.data.frame.mix_irt <- function(x, ...) {
  out <- data.frame(respondent = rownames(x$w), x = as.numeric(x$x),
                    stringsAsFactors = FALSE)
  out <- cbind(out, as.data.frame(x$w))
  out$type <- classify(x)
  rownames(out) <- NULL
  out
}

#' @rdname as.data.frame.mix_irt
#' @export
as.data.frame.mix_irt_multi <- function(x, ...) {
  out <- data.frame(respondent = rownames(x$w), x = as.numeric(x$x),
                    round = x$round, stringsAsFactors = FALSE)
  out <- cbind(out, as.data.frame(x$w))
  out$type <- classify(x)
  rownames(out) <- NULL
  out
}

#' Item parameters of a mixture IRT fit
#'
#' @param object A \code{"mix_irt"} fit.
#' @param ... Unused.
#' @return A data frame with one row per item: \code{intercept} and
#'   \code{slope} of the two-parameter logistic model for Downsians, and
#'   \code{conversian_prob}, the probability that a Conversian answers 1.
#' @export
coef.mix_irt <- function(object, ...) object$items
