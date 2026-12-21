#' mixirt: Mixture IRT Models for Classifying Survey Respondents
#'
#' Fits the mixture item response model of Fowler, Hill, Lewis, Tausanovitch,
#' Vavreck, and Warshaw (2023). Each survey respondent is treated as one of
#' three types:
#'
#' * **Downsian**: answers policy questions according to a one-dimensional
#'   ideal point, following a two-parameter logistic item response model;
#' * **Conversian**: holds a bundle of positions that are idiosyncratic to
#'   the item, with no underlying ideological dimension (each item has its
#'   own probability shared by all Conversians);
#' * **Inattentive**: answers at random.
#'
#' The EM algorithm alternates between estimating the IRT parameters
#' (weighting each respondent by their posterior probability of being
#' Downsian) and updating the posterior type probabilities.
#'
#' The main entry point is [mix_irt()]. Use [classify()] to turn posterior
#' probabilities into a modal type, [simulate_mixture()] to generate data
#' with known types, and the bundled [cces2010_module] data set to
#' reproduce the estimates in the original paper.
#'
#' @references
#' Fowler, A., Hill, S. J., Lewis, J. B., Tausanovitch, C., Vavreck, L., and
#' Warshaw, C. (2023). "Moderates." *American Political Science Review*
#' 117(2): 643-660. \doi{10.1017/S0003055422000818}.
#'
#' Fowler, A., Hill, S. J., Lewis, J. B., Tausanovitch, C., Vavreck, L., and
#' Warshaw, C. (2026). "Assessing Moderation and Multidimensionality with
#' Mixture Models: A Reply to Broockman and Lauderdale." Working paper.
#'
#' @keywords internal
"_PACKAGE"

## usethis namespace: start
#' @importFrom Rcpp sourceCpp
#' @useDynLib mixirt, .registration = TRUE
## usethis namespace: end
NULL
