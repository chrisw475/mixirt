# mixirt

Standard ideal-point models assume that every survey respondent answers
policy questions from a position on a single liberal-conservative
dimension, so anyone who mixes liberal and conservative answers lands in
the middle of the scale. **mixirt** fits the mixture item response model
of Fowler, Hill, Lewis, Tausanovitch, Vavreck, and Warshaw (2023,
*American Political Science Review*, “Moderates”), which instead treats
each respondent as one of three types: *Downsian* respondents answer
according to a one-dimensional ideal point (a two-parameter logistic IRT
model); *Conversian* respondents hold bundles of issue positions that
are idiosyncratic to each item and are not organized by an ideological
dimension; and *inattentive* respondents answer at random. An EM
algorithm alternates between refitting the IRT model with respondents
weighted by their probability of being Downsian and updating every
respondent’s posterior probability of belonging to each type.

The package gives you
[`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md),
which returns those posterior type probabilities together with an ideal
point for every respondent, the item parameters, and the log-likelihood
path;
[`classify()`](https://chrisw475.github.io/mixirt/reference/classify.md)
for modal types;
[`mix_irt_multi()`](https://chrisw475.github.io/mixirt/reference/mix_irt_multi.md)
for the drop-and-refit extension that recovers a second Conversian
group;
[`simulate_mixture()`](https://chrisw475.github.io/mixirt/reference/simulate_mixture.md)
for data with known types; and the 2010 CCES module analyzed in the
paper as `cces2010_module`. The code is a direct port of the paper’s
replication archive with the marginal likelihood moved to C++: with the
same seed it reproduces the archive’s estimates on the CCES module
(ideal-point correlation 1.000, 99.6% agreement in classifications).

## Installation

The package is not on CRAN. Install the development version from GitHub:

``` r

# install.packages("remotes")
remotes::install_github("chrisw475/mixirt")
```

Part of the model is written in C++ (via Rcpp), so you need a C++
toolchain: [Rtools](https://cran.r-project.org/bin/windows/Rtools/) on
Windows, the Xcode command line tools (`xcode-select --install`) on
macOS, and `r-base-dev` or the equivalent on Linux.

## Quick start

Simulate 500 respondents answering 20 items, fit the model, and compare
the estimated types with the truth. Ten EM iterations are plenty for a
small simulated data set and take a few seconds; the default of 30
iterations matches the paper.

``` r

library(mixirt)

sim <- simulate_mixture(n = 500, k = 20, seed = 1)
fit <- mix_irt(sim$y, max_iter = 10, seed = 1, anchor = sim$x)
fit
#> Mixture IRT model (mixirt)
#>   500 respondents, 20 items, 10 EM iterations
#>   Estimated type shares:
#>    Downsian  Conversian Inattentive 
#>       0.686       0.218       0.096
```

[`classify()`](https://chrisw475.github.io/mixirt/reference/classify.md)
gives each respondent’s modal type:

``` r

table(classify(fit))
#> 
#>    Downsian  Conversian Inattentive 
#>         356         109          35

table(truth = sim$type, estimated = classify(fit))
#>              estimated
#> truth         Downsian Conversian Inattentive
#>   Downsian         344         24           5
#>   Conversian        12         74          16
#>   Inattentive        0         11          14
```

The ideal points are standardized and, because the likelihood does not
pin down their sign, oriented by `anchor`: a variable that should
correlate positively with the ideal point. Here the true ideal points
serve as the anchor (they are `NA` for non-Downsians, which is fine);
with real data use something like party identification. Among the true
Downsians the estimated and true ideal points correlate at 0.89:

``` r

cor(fit$x, sim$x, use = "complete.obs")
#> [1] 0.8910139

head(as.data.frame(fit))
#>   respondent          x  Downsian Conversian Inattentive       type
#> 1          1 -0.4682736 0.9241494 0.06463964 0.011210953   Downsian
#> 2          2 -0.6874826 0.9206009 0.07305966 0.006339413   Downsian
#> 3          3  0.5068467 0.9523606 0.03982744 0.007811952   Downsian
#> 4          4 -0.5749899 0.7082331 0.28675825 0.005008694   Downsian
#> 5          5 -0.3358684 0.9540949 0.04357013 0.002335006   Downsian
#> 6          6 -0.2663498 0.3175058 0.66313944 0.019354733 Conversian
```

`coef(fit)` returns the item intercepts and slopes and the Conversian
response probability for each item, and `summary(fit)` adds the final
log-likelihood and the distribution of ideal points among modal
Downsians.

## Summaries, plots and checks

A few helpers cover what most analyses need after the fit:

``` r

type_shares(fit, weights = wt, by = party)  # shares overall and by group, weighted
item_profile(fit, sim$y)                    # how each type answers each item
plot(fit)                                   # ideal points, and type by ideal point
check_recovery(fit, sim$y)                  # are the types recoverable on data like this?
check_recovery(fit, sim$y, scenario = "all_downsian")  # Conversians produced from nothing
```

[`check_recovery()`](https://chrisw475.github.io/mixirt/reference/check_recovery.md)
matters most with short surveys. It simulates responses from your fitted
model, refits, and reports how many respondents are classified
correctly. With `scenario = "all_downsian"` it reports how many
Conversians the model finds when every simulated respondent is a
Downsian, and with `n_conversian = 2` how large a second Conversian
group the drop-and-refit procedure produces from nothing. With 20 to 40
items those shares can be large, so run the check before interpreting a
Conversian share or a second group.

The model needs items coded 0/1.
[`dichotomize()`](https://chrisw475.github.io/mixirt/reference/dichotomize.md)
collapses four-, five- and seven-point items under one stated rule, and
[`item_profile()`](https://chrisw475.github.io/mixirt/reference/item_profile.md)
accepts an agree/disagree key to flag a Conversian class made up of
respondents who agree with whatever they are asked.

## Real data

`cces2010_module` holds the 1,300 respondents of the 2010 CCES module
used in the paper and its pool of 133 binary policy items (coded 1 for
the conservative position); each respondent answered a random subset of
the items (median 93). A full fit with the paper’s settings takes about
a minute:

``` r

items <- cces2010_module[, -(1:2)]   # drop respondent and pid3
rownames(items) <- cces2010_module$respondent   # carried through as the id
fit <- mix_irt(items, seed = 1, anchor = cces2010_module$pid3)
fit$p   # roughly 77% Downsian, 22% Conversian, 1% inattentive
```

The vignette “Classifying survey respondents with mixirt”
([`vignette("classifying-respondents", package = "mixirt")`](https://chrisw475.github.io/mixirt/articles/classifying-respondents.md))
walks through this fit, how to read the respondent- and item-level
output, and
[`mix_irt_multi()`](https://chrisw475.github.io/mixirt/reference/mix_irt_multi.md),
which drops the respondents classified as Conversian and refits to
recover a second Conversian group.

## Citation

If you use the package, please cite the paper that introduced the model:

> Fowler, Anthony, Seth J. Hill, Jeffrey B. Lewis, Chris Tausanovitch,
> Lynn Vavreck, and Christopher Warshaw. 2023. “Moderates.” *American
> Political Science Review* 117(2): 643-660.
> <https://doi.org/10.1017/S0003055422000818>

The second Conversian group in
[`mix_irt_multi()`](https://chrisw475.github.io/mixirt/reference/mix_irt_multi.md)
and the simulation design in
[`simulate_mixture()`](https://chrisw475.github.io/mixirt/reference/simulate_mixture.md)
follow the authors’ reply to Broockman and Lauderdale:

> Fowler, Anthony, Seth J. Hill, Jeffrey B. Lewis, Chris Tausanovitch,
> Lynn Vavreck, and Christopher Warshaw. 2026. “Assessing Moderation and
> Multidimensionality with Mixture Models: A Reply to Broockman and
> Lauderdale.” Working paper.

`citation("mixirt")` prints both the article and a package entry.

## License

GPL-3. See `LICENSE.md`.
