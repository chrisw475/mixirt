# Collapse ordinal survey items to 0/1

[`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md)
needs items coded 0/1, but most surveys ask policy questions on four-,
five-, or seven-point scales. `dichotomize()` applies one stated rule to
every item: a response above the scale midpoint becomes 1, a response
below it becomes 0, and a response exactly at the midpoint (only
possible on scales with an odd number of points) is handled by `middle`.

## Usage

``` r
dichotomize(
  x,
  middle = c("low", "high", "na"),
  reverse = FALSE,
  range = NULL,
  cut = NULL
)
```

## Arguments

- x:

  A numeric vector, or a matrix or data frame of items in columns.
  Responses must be numeric codes in which a larger number means more of
  the same thing. Recode "don't know" and similar codes to `NA` first.

- middle:

  What to do with a response exactly at the scale midpoint: `"low"` (the
  default) scores it 0, `"high"` scores it 1, and `"na"` treats it as
  missing. This holds whether or not the item is reversed, so with
  `reverse = TRUE` and `middle = "low"` a seven-point scale becomes
  points 1 to 3 versus points 4 to 7.

- reverse:

  Logical: code the low end of the scale as 1 instead of the high end.
  One value, or one per item.

- range:

  Optional scale endpoints, `c(lowest, highest)`. By default the
  smallest and largest observed value of each item are used, which is
  wrong if nobody chose an end category. For a matrix or data frame,
  give one pair for all items or a two-row matrix with one column per
  item.

- cut:

  Optional cut point that replaces the midpoint: responses above `cut`
  are scored 1 (before `reverse`). One value, or one per item.

## Value

An object of the same shape as `x` holding 0, 1 and `NA`.

## Details

With the default `middle = "low"`, a four-point favor/oppose item
becomes favor versus oppose, a three-point increase/same/decrease item
becomes the top category versus the other two, and a seven-point scale
becomes points 5 to 7 versus points 1 to 4. Use `reverse = TRUE` for
items whose low end should be coded 1, so that 1 means the same side
(say, the liberal answer) on every item. The direction is cosmetic for
the fit, which estimates the sign of every item's slope, but a common
direction makes the output easier to read.

Collapsing discards the intensity of opinion. Check how sensitive the
type shares are to `middle` before leaning on them.

## See also

[`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md)

## Examples

``` r
# a four-point item: 1 = strongly oppose ... 4 = strongly favor
dichotomize(c(1, 2, 3, 4, NA))
#> [1]  0  0  1  1 NA

# a seven-point scale, with the midpoint treated three ways
dichotomize(1:7)
#> [1] 0 0 0 0 1 1 1
dichotomize(1:7, middle = "na")
#> [1]  0  0  0 NA  1  1  1

# several items at once; the second is worded in the opposite direction
items <- data.frame(a = c(1, 2, 3, 4), b = c(4, 3, 2, 1))
dichotomize(items, reverse = c(FALSE, TRUE))
#>   a b
#> 1 0 0
#> 2 0 0
#> 3 1 1
#> 4 1 1
```
