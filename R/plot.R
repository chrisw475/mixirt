# Internal: the two standard pictures of a fit, drawn with base graphics.
#   xx    ideal points, one per respondent
#   w     matrix of posterior type probabilities (columns = types)
#   down  logical, TRUE for respondents whose modal type is Downsian
draw_fit <- function(xx, w, down, which, wt, xlim, bandwidth, col, legend, ...) {
  ok <- is.finite(xx)
  xx <- xx[ok]; w <- w[ok, , drop = FALSE]; down <- down[ok]; wt <- wt[ok]
  if (length(xx) < 2) stop("Not enough respondents with ideal points to plot.", call. = FALSE)
  if (is.null(xlim)) {
    # the central 99 percent, so a few extreme scores do not flatten the picture
    xlim <- as.numeric(stats::quantile(xx, c(0.005, 0.995)))
  }
  h <- bandwidth * stats::sd(xx)
  types <- colnames(w)
  n_conv <- sum(grepl("^Conversian", types))
  if (is.null(col)) {
    # the papers' convention: Downsian black, Conversian dark gray, inattentive light gray
    col <- c("black", rep("grey45", n_conv), "grey75")
  }
  col <- rep_len(col, length(types))
  lty <- c(1, seq_len(n_conv), 1)

  grid <- seq(xlim[1], xlim[2], length.out = 121)
  # kernel-weighted mean of each type probability at each grid point
  K <- stats::dnorm(outer(grid, xx, "-") / h)            # grid x respondents
  K <- sweep(K, 2, wt, "*")
  mass <- rowSums(K)
  curves <- K %*% w / mass
  curves[mass < 5 * stats::dnorm(0) * mean(wt), ] <- NA   # too few respondents nearby
  colnames(curves) <- types

  dens <- function(sel) {
    stats::density(xx[sel], weights = wt[sel] / sum(wt[sel]), bw = h,
                   from = xlim[1], to = xlim[2], n = 512)
  }
  d_all <- dens(rep(TRUE, length(xx)))
  d_down <- if (sum(down) > 1) dens(down) else NULL

  if (which == "both") {
    op <- graphics::par(mfrow = c(1, 2))
    on.exit(graphics::par(op), add = TRUE)
  }
  if (which %in% c("both", "density")) {
    ymax <- max(d_all$y, if (!is.null(d_down)) d_down$y)
    graphics::plot(d_all$x, d_all$y, type = "l", lwd = 2, col = "grey60", xlim = xlim, ylim = c(0, ymax),
                   xlab = "Estimated ideal point", ylab = "Density", main = "Ideal points", ...)
    if (!is.null(d_down)) graphics::lines(d_down$x, d_down$y, lwd = 2, col = "black")
    if (legend) {
      graphics::legend("topright", bty = "n", lwd = 2, col = c("grey60", "black"),
                       legend = c("All respondents", "Downsians only"), cex = 0.85)
    }
  }
  if (which %in% c("both", "types")) {
    graphics::plot(NA, xlim = xlim, ylim = c(0, 1), xlab = "Estimated ideal point",
                   ylab = "Mean posterior probability", main = "Type by ideal point", ...)
    for (j in seq_along(types)) graphics::lines(grid, curves[, j], lwd = 2, col = col[j], lty = lty[j])
    if (legend) {
      graphics::legend("right", bty = "n", lwd = 2, col = col, lty = lty, legend = types, cex = 0.85)
    }
  }
  invisible(list(density = data.frame(x = d_all$x, all = d_all$y,
                                      downsian = if (is.null(d_down)) NA_real_ else d_down$y),
                 types = data.frame(x = grid, curves, check.names = FALSE)))
}

#' Plot a mixture IRT fit
#'
#' Draws the two pictures used throughout Fowler et al. (2023): the
#' distribution of ideal points for all respondents and for Downsians only,
#' and the probability of each type as a function of the ideal point. The
#' second panel shows where on the ideological scale the Conversian and
#' inattentive respondents sit.
#'
#' @param x A `"mix_irt"` or `"mix_irt_multi"` fit. For the latter the
#'   first-round ideal points are used.
#' @param which `"both"` (the default) draws the two panels side by side;
#'   `"density"` or `"types"` draws one.
#' @param weights Optional survey weights, one per row of the data the
#'   model was fit to.
#' @param xlim Horizontal range. Defaults to the central 99 percent of the
#'   ideal points, because respondents who give the same answer to every
#'   item can receive very large scores.
#' @param bandwidth Smoothing bandwidth, in standard deviations of the
#'   ideal points.
#' @param col Colors for the types, in the order of the columns of `x$w`.
#'   The default follows the papers: Downsian black, Conversian dark gray,
#'   inattentive light gray.
#' @param legend Draw legends?
#' @param ... Further graphical parameters passed to [graphics::plot()].
#'
#' @return Invisibly, a list with the plotted curves: `density` (a data
#'   frame with `x`, `all` and `downsian`) and `types` (a data frame with
#'   `x` and one column per type), for redrawing with another graphics
#'   system.
#'
#' @examples
#' sim <- simulate_mixture(n = 500, k = 20, seed = 9)
#' fit <- mix_irt(sim$y, max_iter = 8, seed = 9, anchor = sim$x)
#' plot(fit)
#' curves <- plot(fit, which = "types")
#' head(curves$types)
#' @seealso [type_shares()], [item_profile()]
#' @export
plot.mix_irt <- function(x, which = c("both", "density", "types"), weights = NULL,
                         xlim = NULL, bandwidth = 0.15, col = NULL, legend = TRUE, ...) {
  which <- match.arg(which)
  wt <- align_to_fit(weights, x, "weights")
  if (is.null(wt)) wt <- rep(1, nrow(x$w))
  if (!is.numeric(wt) || anyNA(wt) || any(wt < 0)) {
    stop("`weights` must be non-negative numbers with no missing values.", call. = FALSE)
  }
  draw_fit(as.numeric(x$x), x$w, classify(x) == "Downsian", which, wt, xlim, bandwidth, col, legend, ...)
}

#' @rdname plot.mix_irt
#' @export
plot.mix_irt_multi <- plot.mix_irt
