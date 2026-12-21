# Simulate responses from the mixture model

Generates a response matrix in which each respondent is Downsian,
Conversian, or inattentive with known type, following the simulation
used for Figure A of the reply to Broockman and Lauderdale.

## Usage

``` r
simulate_mixture(
  n = 1000,
  k = 20,
  type_probs = c(0.73, 0.22, 0.05),
  conversian_probs = NULL,
  seed = NULL
)
```

## Arguments

- n:

  Number of respondents.

- k:

  Number of items.

- type_probs:

  Probabilities of the Downsian, Conversian, and inattentive types.

- conversian_probs:

  Optional vector of length `k` giving the Conversian response
  probabilities; drawn at random if `NULL`.

- seed:

  Optional integer for reproducibility.

## Value

A list with the 0/1 response matrix `y`, the factor `type`, the numeric
vector `x` of true ideal points (`NA` for non-Downsians), the item
parameters `a` (intercepts) and `b` (slopes), and `conversian_probs`.

## Details

Downsians have ideal points drawn from a standard normal and answer
according to a two-parameter logistic model with item intercepts drawn
uniformly on (-3, 3) and slopes drawn from the union of (-3, -1) and (1,
3), so every item discriminates. Conversians answer each item
independently with an item-specific probability drawn uniformly on (0.1,
0.9). Inattentives answer each item with probability 0.5.

## Examples

``` r
sim <- simulate_mixture(n = 100, k = 10, seed = 1)
table(sim$type)
#> 
#>    Downsian  Conversian Inattentive 
#>          72          26           2 
```
