# Fit the mixture IRT model

Classifies survey respondents as Downsian, Conversian, or inattentive
and estimates a one-dimensional ideal point for each, using the EM
algorithm of Fowler et al. (2023). See the package overview
([mixirt-package](https://chrisw475.github.io/mixirt/reference/mixirt-package.md))
for the three response models.

## Usage

``` r
mix_irt(
  y,
  max_iter = 30,
  inner_iter = 40,
  tol = 0,
  n_draws = 1000,
  prior = c(5, 1, 1),
  seed = NULL,
  anchor = NULL,
  standardize = TRUE,
  verbose = FALSE
)
```

## Arguments

- y:

  A matrix or data frame of item responses coded 0/1, with respondents
  in rows and items in columns. `NA` marks a missing response. Data
  frame columns may be numeric, logical, character (`"0"`/`"1"`; empty
  strings and `"NA"` count as missing), or factors with levels
  `"0"`/`"1"`; anything else is an error. Row names are carried through
  to the results as the respondent identifier, so set them to your id
  variable before fitting. Items nobody answered are dropped;
  respondents who answered nothing are dropped with a message. At least
  two items and two respondents with responses are required.

- max_iter:

  Maximum number of EM iterations. The original paper used 30.

- inner_iter:

  IRT majorization iterations per EM step. The original paper used 40.

- tol:

  Convergence tolerance on the largest change in the mixing proportions
  between EM iterations. The default `0` runs all `max_iter` iterations,
  matching the original code.

- n_draws:

  Number of ideal-point draws used to approximate the marginal IRT
  likelihood.

- prior:

  Dirichlet concentration used to draw the random starting type
  probabilities. The default favors the Downsian type, as in the
  original code.

- seed:

  Optional integer. When supplied the fit is reproducible; the caller's
  random number stream is restored afterwards.

- anchor:

  Optional numeric vector, one entry per row of `y`, used only to orient
  the ideal-point sign (see Details). A factor or logical vector is
  converted with [`as.numeric()`](https://rdrr.io/r/base/numeric.html).
  `NA` is allowed; at least three non-missing values are needed,
  otherwise the sign is left as is with a warning.

- standardize:

  Standardize ideal points to mean 0, sd 1? Default `TRUE`.

- verbose:

  Print the mixing proportions after each iteration?

## Value

An object of class `"mix_irt"`: a list with

- x:

  numeric vector of ideal points (one per retained respondent).

- w:

  numeric matrix of posterior type probabilities with columns
  `Downsian`, `Conversian`, `Inattentive`.

- p:

  the estimated mixing proportions (column means of `w`).

- items:

  data frame of item parameters: `intercept`, `slope`, and the
  Conversian response probability `conversian_prob`.

- loglik:

  the mixture log-likelihood at each EM iteration.

- iterations, converged:

  number of EM iterations run and whether the `tol` criterion was met.

- n, k:

  numbers of respondents and items used.

- kept_rows:

  logical vector, named by the input row names, marking which rows of
  the input were retained.

- dropped_items:

  names of items with no responses.

- standardized:

  logical: were the ideal points standardized?

- call:

  the matched call.

Use
[`classify()`](https://chrisw475.github.io/mixirt/reference/classify.md)
for modal types,
[`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) for a
respondent-level table, and
[`coef()`](https://rdrr.io/r/stats/coef.html) for item parameters.
[`type_shares()`](https://chrisw475.github.io/mixirt/reference/type_shares.md)
gives weighted shares overall and by group,
[`item_profile()`](https://chrisw475.github.io/mixirt/reference/item_profile.md)
shows what each type looks like item by item,
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws the
standard figures, and
[`check_recovery()`](https://chrisw475.github.io/mixirt/reference/check_recovery.md)
tests how far the classifications can be trusted for a survey of this
length.

## Details

Each outer iteration (1) refits the IRT model with respondents weighted
by their current probability of being Downsian, (2) re-estimates the
Conversian item probabilities with respondents weighted by their
probability of being Conversian, (3) approximates each respondent's
marginal IRT likelihood by averaging over `n_draws` ideal points drawn
from the current Downsian population, and (4) updates the posterior type
probabilities and the mixing proportions.

The ideal-point scale and sign are not identified by the likelihood. By
default ideal points are standardized to mean 0 and standard deviation 1
across all respondents, with item parameters adjusted so fitted
probabilities are unchanged. The sign is fixed only if you supply
`anchor`, a variable that should be positively correlated with the ideal
point (for example party identification coded from Democrat to
Republican); otherwise the sign is whatever the SVD returns.

The model takes the strongest pattern in the responses to be the
ideological dimension. If a large block of respondents gives nearly
identical answers for some other reason, for example by agreeing with
every statement, the dimension can latch onto that block instead, and
respondents with ordinary ideological views are then labeled Conversian.
Starting from a different `seed` does not cure this. Check that the
ideal points line up with something you trust, such as party
identification, before interpreting the types, and look at
[`item_profile()`](https://chrisw475.github.io/mixirt/reference/item_profile.md)
to see what the Conversian class contains.

## References

Fowler, A., Hill, S. J., Lewis, J. B., Tausanovitch, C., Vavreck, L.,
and Warshaw, C. (2023). "Moderates." *American Political Science Review*
117(2): 643-660.
[doi:10.1017/S0003055422000818](https://doi.org/10.1017/S0003055422000818)
.

## See also

[`mix_irt_multi()`](https://chrisw475.github.io/mixirt/reference/mix_irt_multi.md)
for the second-Conversian-group extension,
[`dichotomize()`](https://chrisw475.github.io/mixirt/reference/dichotomize.md)
to prepare ordinal items,
[`simulate_mixture()`](https://chrisw475.github.io/mixirt/reference/simulate_mixture.md),
[cces2010_module](https://chrisw475.github.io/mixirt/reference/cces2010_module.md).

## Examples

``` r
sim <- simulate_mixture(n = 500, k = 20, seed = 1)
fit <- mix_irt(sim$y, max_iter = 10, seed = 1, anchor = sim$x)
fit
#> Mixture IRT model (mixirt)
#>   500 respondents, 20 items, 10 EM iterations
#>   Estimated type shares:
#>    Downsian  Conversian Inattentive 
#>       0.686       0.218       0.096 
table(truth = sim$type, estimated = classify(fit))
#>              estimated
#> truth         Downsian Conversian Inattentive
#>   Downsian         344         24           5
#>   Conversian        12         74          16
#>   Inattentive        0         11          14
```
