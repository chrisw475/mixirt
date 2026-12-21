# Classifying survey respondents with mixirt

## The model in one paragraph

Standard ideal-point models assume every survey respondent answers
policy questions according to a position on a liberal-conservative
dimension. Fowler et al. (2023) relax that assumption with a mixture of
three response processes:

- **Downsians** answer according to a one-dimensional ideal point
  $`x_i`$, with $`\Pr(y_{ij} = 1) = \text{logit}^{-1}(a_j + b_j x_i)`$
  for item $`j`$.
- **Conversians** hold positions that are unrelated to any single
  dimension. Each item has its own probability $`\pi_j`$ of a
  conservative answer, shared by all Conversians, and answers are
  independent across items.
- **Inattentives** answer each item with probability one half.

The EM algorithm in
[`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md)
estimates the item parameters, the Conversian item probabilities, the
mixing proportions, and for every respondent a posterior probability of
belonging to each type. The paper’s central finding is that many
respondents who look “moderate” in a one-dimensional model are
Conversians: they hold a mix of strong liberal and strong conservative
positions rather than centrist ones.

This vignette uses dplyr, tidyr, and ggplot2 for data handling and
plotting. The package itself depends only on Rcpp.

``` r

library(mixirt)
library(dplyr)
library(tidyr)
library(ggplot2)
theme_set(theme_minimal(base_size = 12))
```

## The 2010 CCES module

The package ships the data set from the original paper: 1,300
respondents to the authors’ 2010 Cooperative Congressional Election
Study module, each asked a random subset of 133 binary policy questions.
Items are coded 1 for the conservative position. The first two columns
are a row number and three-point party identification. The survey’s own
respondent identifiers are not included.

``` r

data(cces2010_module)
glimpse(cces2010_module[, 1:6])
#> Rows: 1,300
#> Columns: 6
#> $ respondent                    <chr> "1", "2", "3", "4", "5", "6", "7", "8", …
#> $ pid3                          <int> 2, 3, 2, 3, NA, 2, 1, 1, 3, 2, 1, 3, 1, …
#> $ cces2006_climatechange        <int> 0, 1, 0, 1, 1, 1, 0, 0, 1, 0, 0, 1, 0, 0…
#> $ cces2006_gaymarriageamendment <int> 0, 1, 0, 1, 0, 0, 0, 0, 1, 1, 0, 1, 0, 1…
#> $ cces2006_abortion             <int> 0, 1, 0, 1, 1, 0, 0, 0, 1, 0, 0, 1, 0, 0…
#> $ cces2006_environment          <int> 0, 1, 1, 1, 1, 1, 0, 0, 1, 1, 1, 1, 1, 1…
```

[`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md)
wants a matrix or data frame of items only. Row names are carried
through to every result as the respondent identifier, so set them to the
id variable before fitting; that makes joining the estimates back onto
the survey file trivial later.

``` r

items <- cces2010_module |>
  select(-respondent, -pid3) |>
  as.matrix()
rownames(items) <- cces2010_module$respondent
dim(items)
#> [1] 1300  133
```

Each respondent saw only part of the item pool, and
[`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md)
treats `NA` as missing at random within type.

``` r

tibble(answered = rowSums(!is.na(items))) |>
  summarise(min = min(answered), median = median(answered), max = max(answered))
#> # A tibble: 1 × 3
#>     min median   max
#>   <dbl>  <dbl> <dbl>
#> 1    32     93   129
```

## Fitting the model

The fit below uses the settings from the paper: 30 EM iterations, each
with 40 iterations of the inner IRT step, and 1,000 draws to approximate
the marginal likelihood of the Downsian component. On the 2010 module
this takes a minute or two on a laptop. Two arguments are worth setting
every time: `seed`, so the fit is reproducible, and `anchor`, a variable
that should correlate positively with the ideal point, which fixes the
otherwise arbitrary sign. Here we anchor on party identification (1 =
Democrat, 2 = Independent, 3 = Republican).

``` r

fit <- mix_irt(items, seed = 2010, anchor = cces2010_module$pid3)
fit
```

    #> Mixture IRT model (mixirt)
    #>   1300 respondents, 133 items, 30 EM iterations
    #>   Estimated type shares:
    #>    Downsian  Conversian Inattentive 
    #>       0.771       0.220       0.009

To keep this page quick to build, this fit and the other slow steps
below were run once with exactly the code shown, and their results are
saved with the package. Everything else on the page is computed when the
page is built.

The mean posterior probabilities reproduce the paper’s estimates for
this module: roughly 77 percent Downsian, 22 percent Conversian, and 1
percent inattentive.

``` r

summary(fit)
#> Mixture IRT model (mixirt)
#>   1300 respondents, 133 items
#>   30 EM iterations, final log-likelihood -53045.7
#> 
#> Type shares (mean posterior probability):
#>    Downsian  Conversian Inattentive 
#>       0.771       0.220       0.009 
#> 
#> Modal classification:
#> type
#>    Downsian  Conversian Inattentive 
#>       0.771       0.221       0.008 
#> 
#> Ideal points among modal Downsians:
#>     5%    25%    50%    75%    95% 
#> -1.614 -0.753  0.208  0.935  1.748
```

## Respondent-level results

[`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) returns
one row per respondent with the ideal point, the three posterior
probabilities, and the modal type from
[`classify()`](https://chrisw475.github.io/mixirt/reference/classify.md).

``` r

res <- as_tibble(as.data.frame(fit))
res
#> # A tibble: 1,300 × 6
#>    respondent      x Downsian Conversian Inattentive type    
#>    <chr>       <dbl>    <dbl>      <dbl>       <dbl> <fct>   
#>  1 1          -0.300    1.000   2.99e- 7    4.96e-10 Downsian
#>  2 2           0.488    1.000   3.30e- 9    1.40e- 8 Downsian
#>  3 3          -1.14     1.000   1.36e- 7    2.25e-12 Downsian
#>  4 4           0.730    1.000   2.56e-13    8.67e-12 Downsian
#>  5 5           1.15     1       3.21e-33    2.79e-17 Downsian
#>  6 6           0.229    1.000   1.30e-13    5.94e- 8 Downsian
#>  7 7          -0.710    1.000   6.60e- 5    8.50e- 9 Downsian
#>  8 8          -2.25     1.000   9.30e-11    3.06e-17 Downsian
#>  9 9           1.57     1       4.44e-33    4.38e-20 Downsian
#> 10 10          0.649    1       1.79e-24    2.42e-16 Downsian
#> # ℹ 1,290 more rows
count(res, type) |> mutate(share = n / sum(n))
#> # A tibble: 3 × 3
#>   type            n   share
#>   <fct>       <int>   <dbl>
#> 1 Downsian     1002 0.771  
#> 2 Conversian    287 0.221  
#> 3 Inattentive    11 0.00846
```

Posterior probabilities are sharply bimodal: the model is rarely unsure
about a respondent’s type.

``` r

ggplot(res, aes(Downsian)) +
  geom_histogram(bins = 40, fill = "grey70", colour = "white") +
  labs(x = "Posterior probability of being Downsian", y = "Respondents")
```

![](classifying-respondents_files/figure-html/bimodal-1.png)

The distinctive result of the paper is what happens in the middle of the
ideological scale. The ideal-point distribution among Downsians is
roughly bimodal, while respondents that a conventional one-dimensional
model places near the center are disproportionately Conversian.

``` r

bind_rows(
  res |> mutate(group = "All respondents"),
  res |> filter(type == "Downsian") |> mutate(group = "Downsians only")
) |>
  ggplot(aes(x, colour = group)) +
  geom_density(bw = 0.1, linewidth = 1) +
  scale_colour_manual(values = c("grey55", "black"), name = NULL) +
  coord_cartesian(xlim = c(-3, 3)) +
  labs(x = "Estimated ideology (standardized)", y = "Density") +
  theme(legend.position = "top")
```

![](classifying-respondents_files/figure-html/density-1.png)

``` r

res |>
  pivot_longer(c(Downsian, Conversian, Inattentive),
               names_to = "type_prob", values_to = "prob") |>
  mutate(type_prob = factor(type_prob, c("Downsian", "Conversian", "Inattentive"))) |>
  ggplot(aes(x, prob, colour = type_prob)) +
  geom_smooth(method = "loess", span = 0.25, se = FALSE, linewidth = 1) +
  scale_colour_manual(values = c("black", "grey45", "grey75"), name = NULL) +
  coord_cartesian(xlim = c(-3, 3), ylim = c(0, 1)) +
  labs(x = "Estimated ideology", y = "Posterior type probability") +
  theme(legend.position = "top")
```

![](classifying-respondents_files/figure-html/type_by_ideology-1.png)

## Item parameters

[`coef()`](https://rdrr.io/r/stats/coef.html) returns the two-parameter
logistic intercept and slope for each item, together with the
probability that a Conversian gives the conservative answer.

``` r

item_pars <- as_tibble(coef(fit))
item_pars |>
  arrange(desc(abs(slope))) |>
  slice_head(n = 8)
#> # A tibble: 8 × 4
#>   item                         intercept slope conversian_prob
#>   <chr>                            <dbl> <dbl>           <dbl>
#> 1 cces2010_healthreform            1.09   6.30          0.219 
#> 2 cces2008_universalhealthcare     1.29   5.68          0.267 
#> 3 npat_healthissues1               1.44   4.88          0.316 
#> 4 cces2006_climatechange          -0.383  4.30          0.309 
#> 5 cces2010_recoveryact             0.657  4.00          0.267 
#> 6 naes2004_universalhealthcare     1.41   3.59          0.329 
#> 7 cces2010_kagan                   0.271  3.53          0.344 
#> 8 naes2004_healthchildren         -0.967  3.49          0.0462
```

Items with large slopes separate liberals from conservatives among
Downsians. The Conversian probabilities are informative in a different
way: they describe the bundle of positions that Conversians tend to
hold, which can be conservative on some issues and liberal on others.

``` r

ggplot(item_pars, aes(intercept, conversian_prob)) +
  geom_hline(yintercept = 0.5, linetype = "dotted") +
  geom_point(colour = "grey30") +
  labs(x = "Item intercept (higher = more conservative answers among Downsians)",
       y = "Conversian probability of conservative answer")
```

![](classifying-respondents_files/figure-html/conversian_items-1.png)

## Built-in summaries and plots

The steps above used dplyr and ggplot2 to show what is in a fit. The
package also has helpers for the summaries most analyses need.

[`type_shares()`](https://chrisw475.github.io/mixirt/reference/type_shares.md)
gives the type shares overall and within groups. Pass `weights` for
survey weights. Here the grouping is party identification, and the 95
respondents with no party code appear in their own row.

``` r

type_shares(fit, by = cces2010_module$pid3)
#>             group    n  Downsian Conversian Inattentive
#> 1 All respondents 1300 0.7708966  0.2202539 0.008849445
#> 2               1  457 0.6694755  0.3218642 0.008660259
#> 3               2  365 0.8347974  0.1586116 0.006591027
#> 4               3  383 0.8687533  0.1210902 0.010156501
#> 5       (missing)   95 0.6187554  0.3680775 0.013167105
```

[`item_profile()`](https://chrisw475.github.io/mixirt/reference/item_profile.md)
shows how each type answers each item, with the largest gaps between
Conversians and Downsians first. This is the quickest way to see what
the Conversian class is made of on a given survey.

``` r

item_profile(fit, items)
#> Share answering 1, by modal type (largest Conversian-Downsian gaps first)
#>                             item slope  all Downsian Conversian Inattentive
#>  regulation_takeoverbadcompanies  1.18 0.80     0.93       0.33        0.57
#>              naes2004_inequality  2.57 0.54     0.65       0.07        0.50
#>         redist_minstandardliving  2.16 0.59     0.72       0.14        0.22
#>           naes2004_healthworkers  2.45 0.54     0.64       0.15        0.33
#>       cces2008_housingassistance  2.17 0.64     0.74       0.26        0.20
#>     regulation_carbonmonoxidedet  0.96 0.63     0.74       0.27        0.50
#>           redist_15dollarminwage  1.46 0.77     0.87       0.40        0.40
#>             cces2009_healthcare6  3.34 0.39     0.48       0.02        0.50
#>             cces2009_healthcare2  3.49 0.59     0.69       0.23        0.33
#>          redist_universalgovjobs  0.86 0.78     0.88       0.42        0.30
#>  gap_Conversian
#>           -0.60
#>           -0.58
#>           -0.58
#>           -0.49
#>           -0.48
#>           -0.47
#>           -0.47
#>           -0.46
#>           -0.46
#>           -0.46
#> ... 123 more items in $items
```

On this module the largest gaps are on regulation and redistribution
items. Most Downsians answer 1 on them, the conservative position, and
most Conversians answer 0. On a survey of agree/disagree statements,
give
[`item_profile()`](https://chrisw475.github.io/mixirt/reference/item_profile.md)
a `key` saying which answer means agreement. It then reports how often
each type agrees with statements of both kinds, which reveals a
Conversian class made up of respondents who agree with whatever they are
asked.

[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws the two
standard pictures with base graphics. It returns the plotted curves
invisibly, so the same figures can be rebuilt in ggplot2.

``` r

plot(fit)
```

![](classifying-respondents_files/figure-html/plot_method-1.png)

## How far can the classifications be trusted?

How well the model separates the types depends on the number of items.
[`check_recovery()`](https://chrisw475.github.io/mixirt/reference/check_recovery.md)
measures this for your own survey. It simulates responses from the
fitted model for the same respondents, items and missing answers,
refits, and compares the result with the simulated truth. The refits
below use fewer iterations than the main fit to save time.

``` r

check_recovery(fit, items, seed = 1, max_iter = 15, n_draws = 500)
```

    #> Recovery check (mixirt): simulated from the fitted model, then refit
    #>   1300 respondents, 133 items; scenario: types drawn from the fitted probabilities
    #> 
    #> Simulated type shares:
    #>    Downsian  Conversian Inattentive 
    #>        0.77        0.22        0.01 
    #> 
    #> Recovered shares (modal type):
    #>    Downsian  Conversian Inattentive 
    #>       0.772       0.218       0.010 
    #> 
    #> Respondents classified correctly: 99.4%

With 133 items the types are recovered almost perfectly. The second
check asks a harder question: if every respondent were a Downsian, how
many would the model still call Conversian?

``` r

check_recovery(fit, items, scenario = "all_downsian", seed = 1,
               max_iter = 15, n_draws = 500)
```

    #> Recovery check (mixirt): simulated from the fitted model, then refit
    #>   1300 respondents, 133 items; scenario: every respondent a Downsian
    #> 
    #> Simulated type shares:
    #>    Downsian  Conversian Inattentive 
    #>           1           0           0 
    #> 
    #> Recovered shares (modal type):
    #>    Downsian  Conversian Inattentive 
    #>       0.956       0.044       0.000 
    #> 
    #> Respondents classified correctly: 95.6%
    #> Labeled Conversian or inattentive although none exist: 4.4%

A few percent here, against an estimated Conversian share of 22 percent.
On a survey with about 20 items the same check has returned 10 percent,
so run it before interpreting a Conversian share from a short battery.

The check has one blind spot. It takes the fitted model as its starting
point, so it cannot tell you whether the estimated dimension is really
ideology. For that, confirm that the ideal points separate groups you
know to differ, as the party table at the end of this vignette does.

## A second Conversian group

The reply to Broockman and Lauderdale checks whether a second,
differently patterned Conversian group is hiding among the Downsians.
The procedure is simple: drop everyone whose modal type is Conversian
and fit the model again.
[`mix_irt_multi()`](https://chrisw475.github.io/mixirt/reference/mix_irt_multi.md)
does this and combines the rounds.

``` r

fit2 <- mix_irt_multi(items, n_conversian = 2, seed = 2010,
                      anchor = cces2010_module$pid3)
fit2
```

    #> Mixture IRT model with 2 Conversian groups (mixirt)
    #>   1300 respondents, 133 items
    #>   Estimated type shares:
    #>    Downsian Conversian1 Conversian2 Inattentive 
    #>       0.692       0.213       0.086       0.009

Each respondent’s probabilities come from the last round they took part
in, so a respondent removed as Conversian after round one keeps their
round-one probabilities in the `Conversian1` column, and everyone else
gets round-two probabilities with Conversian mass in `Conversian2`.

``` r

res2 <- as_tibble(as.data.frame(fit2))
count(res2, type) |> mutate(share = n / sum(n))
#> # A tibble: 4 × 3
#>   type            n   share
#>   <fct>       <int>   <dbl>
#> 1 Downsian      891 0.685  
#> 2 Conversian1   287 0.221  
#> 3 Conversian2   110 0.0846 
#> 4 Inattentive    12 0.00923
```

Pooling the two Conversian groups reproduces the 2010 row of Table S2 in
the reply: about 69 percent Downsian, 30 percent Conversian, and 1
percent inattentive. (This module has no survey weights, so the paper’s
figures for it are unweighted. For a survey with weights, replace
[`mean()`](https://rdrr.io/r/base/mean.html) with
[`weighted.mean()`](https://rdrr.io/r/stats/weighted.mean.html).)

``` r

res2 |>
  summarise(Downsian = mean(Downsian),
            Conversian = mean(Conversian1 + Conversian2),
            Inattentive = mean(Inattentive)) |>
  mutate(across(everything(), \(p) round(p, 3)))
#> # A tibble: 1 × 3
#>   Downsian Conversian Inattentive
#>      <dbl>      <dbl>       <dbl>
#> 1    0.692      0.299       0.009
```

A second round always finds some Conversians, so the size of the second
group needs a benchmark.
[`check_recovery()`](https://chrisw475.github.io/mixirt/reference/check_recovery.md)
with `n_conversian = 2` simulates data that contain exactly one
Conversian group and reports how many respondents a second round places
in another.

``` r

check_recovery(fit, items, n_conversian = 2, seed = 1,
               max_iter = 15, n_draws = 500)
```

    #> Recovery check (mixirt): simulated from the fitted model, then refit
    #>   1300 respondents, 133 items; scenario: types drawn from the fitted probabilities
    #> 
    #> Simulated type shares:
    #>    Downsian  Conversian Inattentive 
    #>        0.77        0.22        0.01 
    #> 
    #> Recovered shares (modal type):
    #>    Downsian Conversian1 Conversian2 Inattentive 
    #>       0.749       0.218       0.022       0.010 
    #> 
    #> Respondents classified correctly: 97.2%
    #> Placed in a second or later Conversian group although the simulated data have one: 2.2%

The procedure produces a second group of about 2 percent from nothing,
against the 8 percent found in the real data, so most of the second
group on this module is not an artifact of the procedure. On shorter
surveys the benchmark can be as large as the group itself.

## Surveys with ordinal items

The model needs items coded 0/1.
[`dichotomize()`](https://chrisw475.github.io/mixirt/reference/dichotomize.md)
collapses four-, five- and seven-point items under one rule: responses
above the scale midpoint become 1, and `middle` says what happens to a
response exactly at the midpoint. Use `reverse` for items worded in the
opposite direction, so that 1 means the same side on every item.

``` r

likert <- data.frame(
  raise_taxes = c(1, 2, 3, 4, NA),  # 1 strongly oppose ... 4 strongly favor
  build_wall  = c(4, 4, 2, 1, 3),   # same scale, but favoring is the conservative side
  services    = c(1, 4, 7, 6, 2)    # 1 far fewer services ... 7 many more
)
dichotomize(likert, reverse = c(FALSE, TRUE, FALSE))
#>   raise_taxes build_wall services
#> 1           0          0        0
#> 2           0          0        0
#> 3           1          1        1
#> 4           1          1        1
#> 5          NA          0        0
```

Collapsing discards intensity of opinion, so check that the type shares
do not hinge on the choice of `middle`.

## Using the estimates elsewhere

Join the respondent table back onto the survey data by `respondent`, and
the type and ideal point are ready to use as covariates. Ideal points
run from liberal to conservative because we anchored on party
identification: Democrats average well below zero and Republicans well
above.

``` r

cces2010_module |>
  select(respondent, pid3) |>
  inner_join(res2, by = "respondent") |>
  filter(!is.na(pid3)) |>
  group_by(pid3) |>
  summarise(n = n(),
            mean_ideology = mean(x),
            share_downsian = mean(type == "Downsian"))
#> # A tibble: 3 × 4
#>    pid3     n mean_ideology share_downsian
#>   <int> <int>         <dbl>          <dbl>
#> 1     1   457        -0.804          0.654
#> 2     2   365         0.103          0.745
#> 3     3   383         0.770          0.702
```

Three practical notes:

1.  **Scale and sign.** Ideal points are standardized to mean 0 and
    standard deviation 1 across all respondents by default
    (`standardize = TRUE`). The sign is fixed only through `anchor`;
    without it, larger values may mean more liberal or more conservative
    depending on the run.
2.  **Randomness.** Starting values and the marginal-likelihood draws
    are random, so pass `seed` for reproducible results. Different seeds
    give the same classifications for all but a handful of borderline
    respondents.
3.  **Runtime.** Cost grows with respondents times items times
    `n_draws`. For very large surveys reduce `n_draws` or `max_iter`
    first, and set `verbose = TRUE` to watch the mixing proportions
    settle.

## References

Fowler, A., Hill, S. J., Lewis, J. B., Tausanovitch, C., Vavreck, L.,
and Warshaw, C. (2023). “Moderates.” *American Political Science Review*
117(2): 643-660. <https://doi.org/10.1017/S0003055422000818>

Fowler, A., Hill, S. J., Lewis, J. B., Tausanovitch, C., Vavreck, L.,
and Warshaw, C. (2026). “Assessing Moderation and Multidimensionality
with Mixture Models: A Reply to Broockman and Lauderdale.” Working
paper.
