# Plot a mixture IRT fit

Draws the two pictures used throughout Fowler et al. (2023): the
distribution of ideal points for all respondents and for Downsians only,
and the probability of each type as a function of the ideal point. The
second panel shows where on the ideological scale the Conversian and
inattentive respondents sit.

## Usage

``` r
# S3 method for class 'mix_irt'
plot(
  x,
  which = c("both", "density", "types"),
  weights = NULL,
  xlim = NULL,
  bandwidth = 0.15,
  col = NULL,
  legend = TRUE,
  ...
)

# S3 method for class 'mix_irt_multi'
plot(
  x,
  which = c("both", "density", "types"),
  weights = NULL,
  xlim = NULL,
  bandwidth = 0.15,
  col = NULL,
  legend = TRUE,
  ...
)
```

## Arguments

- x:

  A `"mix_irt"` or `"mix_irt_multi"` fit. For the latter the first-round
  ideal points are used.

- which:

  `"both"` (the default) draws the two panels side by side; `"density"`
  or `"types"` draws one.

- weights:

  Optional survey weights, one per row of the data the model was fit to.

- xlim:

  Horizontal range. Defaults to the central 99 percent of the ideal
  points, because respondents who give the same answer to every item can
  receive very large scores.

- bandwidth:

  Smoothing bandwidth, in standard deviations of the ideal points.

- col:

  Colors for the types, in the order of the columns of `x$w`. The
  default follows the papers: Downsian black, Conversian dark gray,
  inattentive light gray.

- legend:

  Draw legends?

- ...:

  Further graphical parameters passed to
  [`graphics::plot()`](https://rdrr.io/r/graphics/plot.default.html).

## Value

Invisibly, a list with the plotted curves: `density` (a data frame with
`x`, `all` and `downsian`) and `types` (a data frame with `x` and one
column per type), for redrawing with another graphics system.

## See also

[`type_shares()`](https://chrisw475.github.io/mixirt/reference/type_shares.md),
[`item_profile()`](https://chrisw475.github.io/mixirt/reference/item_profile.md)

## Examples

``` r
sim <- simulate_mixture(n = 500, k = 20, seed = 9)
fit <- mix_irt(sim$y, max_iter = 8, seed = 9, anchor = sim$x)
plot(fit)

curves <- plot(fit, which = "types")

head(curves$types)
#>           x Downsian   Conversian  Inattentive
#> 1 -4.496948 0.999994 8.840044e-07 5.102415e-06
#> 2 -4.428586 0.999994 8.840044e-07 5.102415e-06
#> 3 -4.360224       NA           NA           NA
#> 4 -4.291862       NA           NA           NA
#> 5 -4.223500       NA           NA           NA
#> 6 -4.155138       NA           NA           NA
```
