# Fit the mixture model with additional Conversian groups

Implements the extension used in the reply to Broockman and Lauderdale:
after fitting
[`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md),
respondents whose modal type is Conversian are removed and the model is
fit again on the remaining respondents, which can reveal a second,
differently-patterned Conversian group. Repeating the step gives further
groups.

## Usage

``` r
mix_irt_multi(y, n_conversian = 2, ...)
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

- n_conversian:

  Number of Conversian groups, i.e. the number of fitting rounds. `2`
  reproduces the reply paper.

- ...:

  Further arguments passed to
  [`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md)
  (for example `max_iter`, `seed`, `anchor`).

## Value

An object of class `"mix_irt_multi"`: a list with

- fits:

  the `"mix_irt"` fit from each round. Each round's own `kept_rows`
  refers to the respondents that round was fit to, not to the rows of
  `y`; match rounds to your data by row name.

- w:

  posterior type probabilities with one column per type: `Downsian`,
  `Conversian1`, ..., `Inattentive`. Each respondent's probabilities
  come from the last round in which they were included; Conversian mass
  is assigned to that round's group.

- x:

  ideal points from the first round (all respondents).

- round:

  integer vector: the last round each respondent was in.

- p:

  column means of `w`.

- n, k, kept_rows, call:

  as in
  [`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md).

## Details

A later round always finds some Conversians, because it looks for the
response pattern that best separates a subset of the remaining
respondents. With short item batteries that subset can be large even
when no second group exists: on one survey with about 34 items per
respondent, a second round labeled 12 percent of respondents in data
simulated with a single Conversian group. Before interpreting a second
group, compare its size with
[`check_recovery()`](https://chrisw475.github.io/mixirt/reference/check_recovery.md)
run with `n_conversian = 2`.

## See also

[`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md)

## Examples

``` r
sim <- simulate_mixture(n = 500, k = 20, seed = 2)
fit2 <- mix_irt_multi(sim$y, n_conversian = 2, max_iter = 10, seed = 2)
fit2
#> Mixture IRT model with 2 Conversian groups (mixirt)
#>   500 respondents, 20 items
#>   Estimated type shares:
#>    Downsian Conversian1 Conversian2 Inattentive 
#>       0.655       0.196       0.107       0.042 
table(classify(fit2))
#> 
#>    Downsian Conversian1 Conversian2 Inattentive 
#>         335         108          49           8 
```
