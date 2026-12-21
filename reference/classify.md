# Modal respondent type

Assigns each respondent the type with the highest posterior probability.

## Usage

``` r
classify(object, ...)

# S3 method for class 'mix_irt'
classify(object, ...)

# S3 method for class 'mix_irt_multi'
classify(object, ...)
```

## Arguments

- object:

  A `"mix_irt"` or `"mix_irt_multi"` fit.

- ...:

  Unused.

## Value

A factor with one entry per retained respondent. Levels are `Downsian`,
`Conversian`, `Inattentive` for a `"mix_irt"` fit, and `Downsian`,
`Conversian1`, ..., `Inattentive` for a `"mix_irt_multi"` fit.

## Examples

``` r
sim <- simulate_mixture(n = 300, k = 15, seed = 3)
fit <- mix_irt(sim$y, max_iter = 5, seed = 3)
table(classify(fit))
#> 
#>    Downsian  Conversian Inattentive 
#>         223          69           8 
```
