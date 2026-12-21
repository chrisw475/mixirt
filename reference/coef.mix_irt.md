# Item parameters of a mixture IRT fit

Item parameters of a mixture IRT fit

## Usage

``` r
# S3 method for class 'mix_irt'
coef(object, ...)
```

## Arguments

- object:

  A `"mix_irt"` fit.

- ...:

  Unused.

## Value

A data frame with one row per item: `intercept` and `slope` of the
two-parameter logistic model for Downsians, and `conversian_prob`, the
probability that a Conversian answers 1.
