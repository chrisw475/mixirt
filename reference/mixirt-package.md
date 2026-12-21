# mixirt: Mixture IRT Models for Classifying Survey Respondents

Fits the mixture item response model of Fowler, Hill, Lewis,
Tausanovitch, Vavreck, and Warshaw (2023). Each survey respondent is
treated as one of three types:

## Details

- **Downsian**: answers policy questions according to a one-dimensional
  ideal point, following a two-parameter logistic item response model;

- **Conversian**: holds a bundle of positions that are idiosyncratic to
  the item, with no underlying ideological dimension (each item has its
  own probability shared by all Conversians);

- **Inattentive**: answers at random.

The EM algorithm alternates between estimating the IRT parameters
(weighting each respondent by their posterior probability of being
Downsian) and updating the posterior type probabilities.

The main entry point is
[`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md).
Use
[`classify()`](https://chrisw475.github.io/mixirt/reference/classify.md)
to turn posterior probabilities into a modal type,
[`simulate_mixture()`](https://chrisw475.github.io/mixirt/reference/simulate_mixture.md)
to generate data with known types, and the bundled
[cces2010_module](https://chrisw475.github.io/mixirt/reference/cces2010_module.md)
data set to reproduce the estimates in the original paper.

## References

Fowler, A., Hill, S. J., Lewis, J. B., Tausanovitch, C., Vavreck, L.,
and Warshaw, C. (2023). "Moderates." *American Political Science Review*
117(2): 643-660.
[doi:10.1017/S0003055422000818](https://doi.org/10.1017/S0003055422000818)
.

Fowler, A., Hill, S. J., Lewis, J. B., Tausanovitch, C., Vavreck, L.,
and Warshaw, C. (2026). "Assessing Moderation and Multidimensionality
with Mixture Models: A Reply to Broockman and Lauderdale." Working
paper.

## See also

Useful links:

- <https://chrisw475.github.io/mixirt/>

- <https://github.com/chrisw475/mixirt>

- Report bugs at <https://github.com/chrisw475/mixirt/issues>

## Author

**Maintainer**: Christopher Warshaw <chris.warshaw@georgetown.edu>

Authors:

- Anthony Fowler

- Seth Hill

- Jeffrey Lewis

- Chris Tausanovitch

- Lynn Vavreck
