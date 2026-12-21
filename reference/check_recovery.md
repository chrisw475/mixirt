# Check how well the model recovers types on data like yours

Simulates a data set from a fitted model, refits the model to it, and
compares the recovered types with the simulated truth. Because the
simulated data keep your respondents, items and (if `y` is supplied)
missing-data pattern, the result says how far the classifications can be
trusted for a survey of this size and length.

## Usage

``` r
check_recovery(
  fit,
  y = NULL,
  scenario = c("fitted", "all_downsian"),
  n_conversian = 1,
  seed = NULL,
  ...
)

# S3 method for class 'mix_irt_check'
print(x, digits = 3, ...)
```

## Arguments

- fit:

  A `"mix_irt"` fit (for a `"mix_irt_multi"` fit, its first round is
  used).

- y:

  Optional: the response data the model was fit to, so that the
  simulated data copy its missing responses. Recommended whenever
  respondents skipped or were not asked some items.

- scenario:

  `"fitted"` or `"all_downsian"`; see
  [`simulate.mix_irt()`](https://chrisw475.github.io/mixirt/reference/simulate.mix_irt.md).

- n_conversian:

  Number of Conversian groups to fit to the simulated data. `1` refits
  with
  [`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md),
  larger values with
  [`mix_irt_multi()`](https://chrisw475.github.io/mixirt/reference/mix_irt_multi.md).

- seed:

  Optional integer for reproducibility.

- ...:

  Settings for the refit, passed to
  [`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md).
  Use the ones the original fit used, for example `max_iter` or
  `n_draws`. Do not pass `anchor`; the sign of the ideal points does not
  matter here.

- x:

  A `"mix_irt_check"` object.

- digits:

  Number of decimal places.

## Value

An object of class `"mix_irt_check"`: a list with `scenario`,
`n_conversian`, `truth` (simulated type shares), `estimated` (mean
posterior shares from the refit), `modal` (shares by modal type),
`confusion` (rows: simulated type; columns: recovered type; row
proportions), `agreement` (share of respondents whose modal type matches
the truth, treating all Conversian groups as one), `spurious` (the share
labeled non-Downsian under `"all_downsian"`, or placed in a second or
later Conversian group when `n_conversian > 1`; otherwise `NA`), and
`refit`.

## Details

Three questions it answers:

- `scenario = "fitted"`: if the fitted model were exactly right, how
  many respondents would be classified correctly, and would the type
  shares be recovered?

- `scenario = "all_downsian"`: if every respondent were a Downsian, how
  many would the model still label Conversian or inattentive? With short
  item batteries this share can be far from zero, because noisy answers
  from centrist Downsians resemble a Conversian pattern. Treat it as the
  share of Conversians the model can produce from nothing.

- `n_conversian = 2` (or more) with `scenario = "fitted"`: the simulated
  data contain exactly one Conversian group, so any respondents placed
  in a second group by
  [`mix_irt_multi()`](https://chrisw475.github.io/mixirt/reference/mix_irt_multi.md)
  were put there by the procedure. Compare that share with the size of
  the second group in the real data before interpreting it.

Each call is one simulated draw. Repeat with different seeds to see how
much the figures move.

## See also

[`simulate.mix_irt()`](https://chrisw475.github.io/mixirt/reference/simulate.mix_irt.md),
[`mix_irt_multi()`](https://chrisw475.github.io/mixirt/reference/mix_irt_multi.md)

## Examples

``` r
sim <- simulate_mixture(n = 300, k = 15, seed = 3)
fit <- mix_irt(sim$y, max_iter = 5, seed = 3)

# would the fitted types be recovered?
check_recovery(fit, sim$y, seed = 4, max_iter = 5)
#> Recovery check (mixirt): simulated from the fitted model, then refit
#>   300 respondents, 15 items; scenario: types drawn from the fitted probabilities
#> 
#> Simulated type shares:
#>    Downsian  Conversian Inattentive 
#>        0.71        0.21        0.08 
#> 
#> Recovered shares (modal type):
#>    Downsian  Conversian Inattentive 
#>        0.69        0.21        0.10 
#> 
#> Respondents classified correctly: 91.7%

# how many Conversians appear when everyone is Downsian?
check_recovery(fit, sim$y, scenario = "all_downsian", seed = 4, max_iter = 5)
#> Recovery check (mixirt): simulated from the fitted model, then refit
#>   300 respondents, 15 items; scenario: every respondent a Downsian
#> 
#> Simulated type shares:
#>    Downsian  Conversian Inattentive 
#>           1           0           0 
#> 
#> Recovered shares (modal type):
#>    Downsian  Conversian Inattentive 
#>       0.873       0.127       0.000 
#> 
#> Respondents classified correctly: 87.3%
#> Labeled Conversian or inattentive although none exist: 12.7%
```
