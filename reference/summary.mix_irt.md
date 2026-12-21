# Summarize a mixture IRT fit

Summarize a mixture IRT fit

## Usage

``` r
# S3 method for class 'mix_irt'
summary(object, ...)

# S3 method for class 'summary.mix_irt'
print(x, digits = 3, ...)
```

## Arguments

- object:

  A `"mix_irt"` fit.

- ...:

  Unused.

- x:

  A `"summary.mix_irt"` object.

- digits:

  Number of decimal places shown when printing.

## Value

A list of class `"summary.mix_irt"` with elements `n` and `k`
(respondents and items), `iterations` and `converged`, `shares` (the
mixing proportions `p`), `modal_shares` (the share of respondents whose
modal type is each type), `loglik` (the log-likelihood path),
`downsian_x` (quantiles of the ideal points among modal Downsians, or
`NULL` if there are none), and `dropped_items`.
