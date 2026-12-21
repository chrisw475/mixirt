# Changelog

## mixirt 0.1.0

Initial release. The package ports the mixture item response model of
Fowler, Hill, Lewis, Tausanovitch, Vavreck, and Warshaw (2023, *American
Political Science Review*, “Moderates”) from the paper’s replication
archive to a documented R package.

- [`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md)
  fits the three-type mixture model (Downsian, Conversian, inattentive)
  by EM, returning posterior type probabilities, a one-dimensional ideal
  point for every respondent, item parameters, and the log-likelihood
  path. With the same `seed` a fit is bitwise reproducible, and on the
  2010 CCES module it reproduces the archive’s ideal points (correlation
  1.000) and type shares.
- [`mix_irt_multi()`](https://chrisw475.github.io/mixirt/reference/mix_irt_multi.md)
  implements the drop-and-refit extension from the reply to Broockman
  and Lauderdale: respondents classified as Conversian are removed and
  the model is refit, yielding a second Conversian group.
- [`classify()`](https://chrisw475.github.io/mixirt/reference/classify.md)
  returns each respondent’s modal type;
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html),
  [`coef()`](https://rdrr.io/r/stats/coef.html),
  [`summary()`](https://rdrr.io/r/base/summary.html), and
  [`print()`](https://rdrr.io/r/base/print.html) methods give
  respondent-level tables, item parameters, and fit summaries for both
  fit classes.
- [`dichotomize()`](https://chrisw475.github.io/mixirt/reference/dichotomize.md)
  collapses four-, five- and seven-point items to the 0/1 coding the
  model needs, under one stated rule.
- [`type_shares()`](https://chrisw475.github.io/mixirt/reference/type_shares.md)
  reports type shares with survey weights and by group;
  [`item_profile()`](https://chrisw475.github.io/mixirt/reference/item_profile.md)
  shows how each type answers each item and, given an agree/disagree
  key, flags a Conversian class made of respondents who agree with
  everything; [`plot()`](https://rdrr.io/r/graphics/plot.default.html)
  draws the ideal-point densities and the type probabilities by ideal
  point.
- [`check_recovery()`](https://chrisw475.github.io/mixirt/reference/check_recovery.md)
  and [`simulate()`](https://rdrr.io/r/stats/simulate.html) simulate
  from a fitted model and refit, to show how many respondents are
  classified correctly, how many Conversians the model reports when
  every respondent is Downsian, and how large a second Conversian group
  the drop-and-refit procedure produces from nothing.
- [`simulate_mixture()`](https://chrisw475.github.io/mixirt/reference/simulate_mixture.md)
  generates response matrices with known types and ideal points,
  following the simulation design used in the reply.
- `cces2010_module` bundles the item responses from the 2010 CCES module
  analyzed in the original paper: 1,300 respondents and 133 items, coded
  1 for the conservative position. The survey’s respondent identifiers
  are not included.
- The marginal IRT likelihood is computed in C++ via Rcpp. The average
  over ideal-point draws is accumulated in log space, so questionnaires
  with thousands of items no longer underflow to `-Inf` as they did in
  the original code; on the CCES module the results are unchanged.
- Vignette “Classifying survey respondents with mixirt” walks through
  fitting the model to the CCES module, reading the output, and the
  second Conversian group.
