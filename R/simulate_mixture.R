#' Simulate responses from the mixture model
#'
#' Generates a response matrix in which each respondent is Downsian,
#' Conversian, or inattentive with known type, following the simulation
#' used for Figure A of the reply to Broockman and Lauderdale.
#'
#' Downsians have ideal points drawn from a standard normal and answer
#' according to a two-parameter logistic model with item intercepts drawn
#' uniformly on (-3, 3) and slopes drawn from the union of (-3, -1) and
#' (1, 3), so every item discriminates. Conversians answer each item
#' independently with an item-specific probability drawn uniformly on
#' (0.1, 0.9). Inattentives answer each item with probability 0.5.
#'
#' @param n Number of respondents.
#' @param k Number of items.
#' @param type_probs Probabilities of the Downsian, Conversian, and
#'   inattentive types.
#' @param conversian_probs Optional vector of length \code{k} giving the
#'   Conversian response probabilities; drawn at random if \code{NULL}.
#' @param seed Optional integer for reproducibility.
#' @return A list with the 0/1 response matrix \code{y}, the factor
#'   \code{type}, the numeric vector \code{x} of true ideal points (\code{NA}
#'   for non-Downsians), the item parameters \code{a} (intercepts) and
#'   \code{b} (slopes), and \code{conversian_probs}.
#' @examples
#' sim <- simulate_mixture(n = 100, k = 10, seed = 1)
#' table(sim$type)
#' @export
simulate_mixture <- function(n = 1000, k = 20, type_probs = c(0.73, 0.22, 0.05),
                             conversian_probs = NULL, seed = NULL) {
  stopifnot(length(type_probs) == 3, all(type_probs >= 0), sum(type_probs) > 0)
  with_seed(seed, {
    type <- factor(sample(c("Downsian", "Conversian", "Inattentive"), n,
                          replace = TRUE, prob = type_probs),
                   levels = c("Downsian", "Conversian", "Inattentive"))
    x <- rep(NA_real_, n)
    y <- matrix(NA_real_, n, k,
                dimnames = list(seq_len(n), sprintf("item%02d", seq_len(k))))
    # Downsians
    a <- stats::runif(k, -3, 3)
    b <- sample(c(stats::runif(k * 2, -3, -1), stats::runif(k * 2, 1, 3)), k)
    nd <- sum(type == "Downsian")
    if (nd > 0) {
      xd <- stats::rnorm(nd)
      x[type == "Downsian"] <- xd
      phat <- stats::plogis(cbind(1, xd) %*% rbind(a, b))
      y[type == "Downsian", ] <- (matrix(stats::runif(nd * k), nd, k) < phat) + 0
    }
    # Conversians
    if (is.null(conversian_probs)) conversian_probs <- stats::runif(k, 0.1, 0.9)
    stopifnot(length(conversian_probs) == k)
    nc <- sum(type == "Conversian")
    if (nc > 0) {
      y[type == "Conversian", ] <- (matrix(stats::runif(nc * k), nc, k) <
                                      rep(conversian_probs, each = nc)) + 0
    }
    # Inattentives
    ni <- sum(type == "Inattentive")
    if (ni > 0) y[type == "Inattentive", ] <- stats::rbinom(ni * k, 1, 0.5)
    list(y = y, type = type, x = x, a = a, b = b,
         conversian_probs = conversian_probs)
  })
}
