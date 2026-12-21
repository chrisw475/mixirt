# Simulate responses from a fitted mixture model

Draws a new response matrix for the same respondents and items, using
the fitted item parameters, ideal points and type probabilities. This is
the building block of
[`check_recovery()`](https://chrisw475.github.io/mixirt/reference/check_recovery.md),
and is useful on its own for parametric bootstraps.

## Usage

``` r
# S3 method for class 'mix_irt'
simulate(
  object,
  nsim = 1,
  seed = NULL,
  y = NULL,
  scenario = c("fitted", "all_downsian"),
  ...
)
```

## Arguments

- object:

  A `"mix_irt"` fit.

- nsim:

  Number of data sets to simulate.

- seed:

  Optional integer for reproducibility. The caller's random number
  stream is restored afterwards.

- y:

  Optional: the response data the model was fit to. If given, its
  pattern of missing responses is copied, so each simulated respondent
  answers the same items as the real one. Without it the simulated data
  are complete.

- scenario:

  `"fitted"` draws each respondent's type from their posterior type
  probabilities, so the simulated population has the fitted mix of
  Downsians, Conversians and inattentives. `"all_downsian"` makes every
  respondent a Downsian who answers from the item response model at
  their estimated ideal point, which gives a world with no Conversians
  or inattentives at all.

- ...:

  Unused.

## Value

For `nsim = 1`, a list with the simulated 0/1 matrix `y`, the factor
`type` of true simulated types, and `x`, the ideal points used (`NA` for
respondents simulated as Conversian or inattentive). For `nsim > 1`, a
list of such lists.

## See also

[`check_recovery()`](https://chrisw475.github.io/mixirt/reference/check_recovery.md),
[`simulate_mixture()`](https://chrisw475.github.io/mixirt/reference/simulate_mixture.md)

## Examples

``` r
sim <- simulate_mixture(n = 300, k = 15, seed = 1)
fit <- mix_irt(sim$y, max_iter = 5, seed = 1)
new <- simulate(fit, seed = 2)
dim(new$y)
#> [1] 300  15
table(new$type)
#> 
#>    Downsian  Conversian Inattentive 
#>         224          56          20 
```
