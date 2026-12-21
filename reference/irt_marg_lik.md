# Marginal log-likelihood of each response profile under the IRT model

For every respondent, integrates the one-dimensional two-parameter
logistic IRT likelihood over a set of ideal-point draws `x` (a Monte
Carlo approximation to the marginal likelihood). This is the "Downsian"
component of the mixture and is called once per EM iteration.

## Usage

``` r
irt_marg_lik(y, x, a, b)
```

## Arguments

- y:

  Numeric matrix of 0/1 responses (respondents in rows, items in
  columns). `NA` entries are skipped.

- x:

  Numeric vector of ideal-point draws to integrate over.

- a:

  Numeric vector of item intercepts (length `ncol(y)`).

- b:

  Numeric vector of item slopes (length `ncol(y)`).

## Value

Numeric vector of length `nrow(y)`: the log of the average, over the
draws in `x`, of the likelihood of each row.

## Details

The average over draws is accumulated in log space with a running
log-sum-exp, and each item's contribution uses a numerically stable
log-sigmoid, so the result stays finite for any number of items and any
size of the linear predictor \\a_j + b_j x\\. (The original code
averaged likelihoods on the natural scale, which underflows to `-Inf`
once every draw's log-likelihood is below about -745, i.e. with roughly
1,500 or more items.) Mathematically the result equals
`log(mean(exp(ll)))`, where `ll` holds the conditional log-likelihood of
the row under each draw.
