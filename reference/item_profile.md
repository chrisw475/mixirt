# Item-by-item profile of the respondent types

Shows how each type answers each item, so you can see what the model's
Conversian class is made of. For every item it reports the share of
respondents answering 1 among all respondents and within each modal
type, next to the item's slope on the ideological dimension, and the gap
between Conversians and Downsians.

## Usage

``` r
item_profile(fit, y, key = NULL, weights = NULL)

# S3 method for class 'mix_irt_profile'
print(x, n = 10, digits = 2, ...)
```

## Arguments

- fit:

  A `"mix_irt"` or `"mix_irt_multi"` fit.

- y:

  The response matrix or data frame the model was fit to.

- key:

  Optional vector with one entry per column of `y` (or named by item)
  describing agree/disagree items: `1` if a response of 1 means the
  respondent agreed with or favored the statement, `-1` if a response of
  0 means that, and `0` or `NA` for items in another format.

- weights:

  Optional survey weights, one per row of `y`.

- x:

  A `"mix_irt_profile"` object.

- n:

  Number of items to print, largest absolute gap first.

- digits:

  Number of decimal places.

- ...:

  Unused.

## Value

An object of class `"mix_irt_profile"`: a list with

- items:

  a data frame with one row per item: `item`, `slope`, `all` (share
  answering 1), one column per type with the share answering 1 among
  respondents whose modal type it is, and a `gap_` column per Conversian
  group (that group minus Downsians).

- agreement:

  if `key` was given, a data frame with one row per type: `n`, the
  agreement rate on items where agreeing is coded 1 (`agree_coded_1`),
  on items where agreeing is coded 0 (`agree_coded_0`), and the share of
  the type's members who agree with at least 90 percent of both kinds
  (`agree_both_90`). Otherwise `NULL`.

Printing shows the items with the largest gaps first.

## Details

The Conversian class is defined only by having its own response
probability on every item, so its content differs from survey to survey.
It can hold respondents with an unusual bundle of positions. It can also
hold a response style. If most items are worded so that agreeing is the
same ideological side, respondents who agree with nearly everything fit
the Conversian class well. Supply `key` to check for this: the function
then reports how often each type agrees with statements, separately for
items where agreeing is coded 1 and items where agreeing is coded 0. A
type that agrees at a high rate in both sets is answering by format, not
by content.

## See also

[`type_shares()`](https://chrisw475.github.io/mixirt/reference/type_shares.md),
[`coef.mix_irt()`](https://chrisw475.github.io/mixirt/reference/coef.mix_irt.md)

## Examples

``` r
sim <- simulate_mixture(n = 500, k = 20, seed = 8)
fit <- mix_irt(sim$y, max_iter = 8, seed = 8)
prof <- item_profile(fit, sim$y)
prof
#> Share answering 1, by modal type (largest Conversian-Downsian gaps first)
#>    item slope  all Downsian Conversian Inattentive gap_Conversian
#>  item01 -1.73 0.64     0.81       0.14        0.57          -0.66
#>  item16  1.45 0.34     0.20       0.74        0.36           0.54
#>  item14 -6.66 0.47     0.36       0.80        0.43           0.44
#>  item02  3.21 0.40     0.29       0.73        0.43           0.44
#>  item10  0.91 0.72     0.83       0.42        0.57          -0.42
#>  item09  1.97 0.56     0.46       0.84        0.43           0.38
#>  item12 -3.04 0.34     0.26       0.59        0.36           0.33
#>  item20 -2.28 0.73     0.81       0.52        0.50          -0.29
#>  item18  1.63 0.30     0.24       0.46        0.43           0.22
#>  item03  2.97 0.36     0.40       0.22        0.71          -0.18
#> ... 10 more items in $items
head(prof$items)
#>     item     slope   all  Downsian Conversian Inattentive gap_Conversian
#> 1 item01 -1.727628 0.636 0.8088643      0.144   0.5714286    -0.66486427
#> 2 item02  3.209353 0.402 0.2880886      0.728   0.4285714     0.43991136
#> 3 item03  2.967779 0.362 0.3988920      0.216   0.7142857    -0.18289197
#> 4 item04  1.765231 0.442 0.4626039      0.360   0.6428571    -0.10260388
#> 5 item05 -2.649708 0.182 0.1495845      0.232   0.5714286     0.08241551
#> 6 item06 -2.559618 0.422 0.3767313      0.528   0.6428571     0.15126870
```
