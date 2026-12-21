# Print a mixture IRT fit

Shows the numbers of respondents and items, the number of EM iterations
(for a `"mix_irt"` fit), and the estimated type shares.

## Usage

``` r
# S3 method for class 'mix_irt'
print(x, digits = 3, ...)

# S3 method for class 'mix_irt_multi'
print(x, digits = 3, ...)
```

## Arguments

- x:

  A `"mix_irt"` or `"mix_irt_multi"` fit.

- digits:

  Number of decimal places shown for the type shares.

- ...:

  Unused.

## Value

`x`, invisibly.

## Examples

``` r
sim <- simulate_mixture(n = 200, k = 12, seed = 5)
fit <- mix_irt(sim$y, max_iter = 3, seed = 5)
print(fit, digits = 2)
#> Mixture IRT model (mixirt)
#>   200 respondents, 12 items, 3 EM iterations
#>   Estimated type shares:
#>    Downsian  Conversian Inattentive 
#>        0.72        0.17        0.12 
```
