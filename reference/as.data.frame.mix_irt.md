# Respondent-level results as a data frame

Respondent-level results as a data frame

## Usage

``` r
# S3 method for class 'mix_irt'
as.data.frame(x, ...)

# S3 method for class 'mix_irt_multi'
as.data.frame(x, ...)
```

## Arguments

- x:

  A `"mix_irt"` or `"mix_irt_multi"` fit.

- ...:

  Unused.

## Value

A data frame with one row per retained respondent: the `respondent` id
(the row names of the input `y`, so set them to your id variable before
fitting), the ideal point `x`, one column per type probability, and the
modal `type`. For a `"mix_irt_multi"` fit the table also has `round`,
the last fitting round each respondent took part in, and `x` is the
first-round ideal point.

## Examples

``` r
sim <- simulate_mixture(n = 200, k = 15, seed = 4)
fit <- mix_irt(sim$y, max_iter = 5, seed = 4)
head(as.data.frame(fit))
#>   respondent          x     Downsian   Conversian  Inattentive        type
#> 1          1 -0.2043187 9.622274e-01 1.997184e-05 0.0377526497    Downsian
#> 2          2  0.2906283 9.988629e-01 2.209719e-05 0.0011150055    Downsian
#> 3          3 -0.9976051 9.925151e-01 3.572441e-06 0.0074813217    Downsian
#> 4          4 -0.7901803 9.858155e-01 4.872806e-05 0.0141357999    Downsian
#> 5          5 -0.1911608 1.599151e-05 4.287732e-01 0.5712107726 Inattentive
#> 6          6  1.0505554 9.995861e-01 8.089471e-05 0.0003329837    Downsian
```
