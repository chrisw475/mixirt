#' 2010 CCES module used in "Moderates"
#'
#' Responses of 1,300 participants in the 2010 Cooperative Congressional
#' Election Study (CCES) module fielded by the authors. The module drew on
#' a pool of 133 binary policy questions, and each respondent was asked a
#' random subset (between 32 and 129 items, median 93), so about 31 percent
#' of the response matrix is missing. This is the data set behind Figures 1
#' and 2 of Fowler et al. (2023) and Figure D and Table S2 of the reply to
#' Broockman and Lauderdale.
#'
#' @format A data frame with 1,300 rows and 135 columns. The first two
#'   columns describe the respondent: \code{respondent}, the row number
#'   from 1 to 1,300 stored as a character string, and
#'   \code{pid3}, three-point party identification coded 1 = Democrat,
#'   2 = Independent, 3 = Republican, with \code{NA} (95 respondents) for
#'   other, not sure, or missing. The remaining 133 columns,
#'   \code{cces2006_climatechange} through \code{cces2010_immigration1},
#'   are the policy items, coded 1 for the conservative position and 0 for
#'   the liberal position, \code{NA} if the item was not asked or not
#'   answered. Item names combine the battery or survey whose wording was
#'   used (for example \code{cces2006}, \code{naes2004}, \code{npat},
#'   \code{redist}, \code{regulation}) with the topic. No survey weights
#'   exist for this module; the paper and the reply analyze it unweighted.
#'
#'   The survey's own respondent identifiers are not included, so the rows
#'   cannot be merged with other CCES variables. Rows are in the order of
#'   the paper's replication archive, which holds the full file.
#' @source Fowler, A., Hill, S. J., Lewis, J. B., Tausanovitch, C.,
#'   Vavreck, L., and Warshaw, C. (2023). "Moderates." *American Political
#'   Science Review* 117(2): 643-660. \doi{10.1017/S0003055422000818}.
#'   Replication archive.
#' @examples
#' data(cces2010_module)
#' items <- cces2010_module[, -(1:2)]   # drop respondent and pid3
#' dim(items)
#' summary(rowSums(!is.na(items)))      # items answered per respondent
#' \donttest{
#' # A short fit for illustration (a few seconds). The paper's settings are
#' # the defaults of mix_irt() and take about a minute on this module.
#' fit <- mix_irt(items, max_iter = 3, inner_iter = 10, n_draws = 200,
#'                seed = 1, anchor = cces2010_module$pid3)
#' fit
#' }
"cces2010_module"
