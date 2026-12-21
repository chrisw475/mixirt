# Type shares, optionally weighted and by group

Summarizes how the respondents divide across the types: the mean
posterior probability of each type, overall and within groups, using
survey weights when supplied. These are the shares reported in the type
tables of Fowler et al. (2023) and the reply.

## Usage

``` r
type_shares(fit, weights = NULL, by = NULL, modal = FALSE)
```

## Arguments

- fit:

  A `"mix_irt"` or `"mix_irt_multi"` fit.

- weights:

  Optional survey weights. Give one per row of the data the model was
  fit to; rows the model dropped are skipped automatically.

- by:

  Optional grouping variable, aligned the same way as `weights`, for
  example party identification or survey wave. Respondents with a
  missing group are reported in a `(missing)` row.

- modal:

  If `TRUE`, report the share of respondents whose most likely type is
  each type instead of mean posterior probabilities.

## Value

A data frame with one row for all respondents and, if `by` is given, one
row per group: `group`, `n` (unweighted count), and one column per type.

## See also

[`classify()`](https://chrisw475.github.io/mixirt/reference/classify.md),
[`item_profile()`](https://chrisw475.github.io/mixirt/reference/item_profile.md)

## Examples

``` r
sim <- simulate_mixture(n = 400, k = 20, seed = 6)
fit <- mix_irt(sim$y, max_iter = 8, seed = 6)
type_shares(fit)
#>             group   n  Downsian Conversian Inattentive
#> 1 All respondents 400 0.6909502  0.2420149  0.06703493

# by a grouping variable, with weights
region <- rep(c("north", "south"), length.out = 400)
wt <- runif(400, 0.5, 2)
type_shares(fit, weights = wt, by = region)
#>             group   n  Downsian Conversian Inattentive
#> 1 All respondents 400 0.7085671  0.2229899  0.06844293
#> 2           north 200 0.7636193  0.1927631  0.04361754
#> 3           south 200 0.6526387  0.2536979  0.09366345
```
