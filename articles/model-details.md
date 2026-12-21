# Model details

This vignette documents the statistical model behind
[`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md)
and the algorithm the package uses to fit it, at the level of detail
needed to report the method in a paper or to modify it. It follows the
implementation line by line: the outer loop in `R/mix_irt.R`, the item
response step in `R/irt_qm.R` and `R/wpca.R`, the two non-ideological
components in `R/type_loglik.R`, and the marginal likelihood in
`src/irt_marg_lik.cpp`. For an applied walkthrough on the 2010 CCES
module see the companion vignette, *Classifying survey respondents with
mixirt*.

**Notation.** There are $`n`$ respondents indexed by $`i`$ and $`k`$
items indexed by $`j`$. The response $`y_{ij} \in \{0, 1\}`$ is coded so
that $`1`$ is the conservative position (any consistent coding works).
Respondents need not answer every item:
$`O_i \subseteq \{1, \ldots, k\}`$ is the set of items respondent $`i`$
answered and $`m_i = |O_i|`$ is its size. Each respondent has an
unobserved type $`t_i \in \{D, C, I\}`$, for Downsian, Conversian, and
inattentive. Throughout, $`\sigma(\eta) = 1 / (1 + e^{-\eta})`$ is the
logistic function.

## 1. Three response models

The mixture combines three ways of answering a battery of policy
questions. Conditional on type, responses are independent across items;
the three models differ in what they assume about the item-level
probabilities.

### Downsian respondents

Downsians answer according to a one-dimensional ideal point $`x_i`$ and
a two-parameter logistic (2PL) item response model,

``` math
\Pr(y_{ij} = 1 \mid t_i = D, x_i) = \sigma(a_j + b_j x_i),
```

with an intercept $`a_j`$ (how conservative the average answer to item
$`j`$ is) and a slope $`b_j`$ (how sharply the item separates liberals
from conservatives; the sign says which answer is the conservative one
on the latent scale). Given $`x_i`$, the log-likelihood of a response
profile is

``` math
\ell_D(y_i \mid x) = \sum_{j \in O_i} \Bigl[ y_{ij} \log \sigma(a_j + b_j x)
  + (1 - y_{ij}) \log \{ 1 - \sigma(a_j + b_j x) \} \Bigr].
```

The ideal point is a respondent-level quantity, so classifying
respondent $`i`$ requires the *marginal* likelihood, which integrates
$`x`$ over the distribution $`G`$ of ideal points in the Downsian
population,

``` math
L_D(y_i) = \int \exp\{ \ell_D(y_i \mid x) \} \, dG(x).
```

The package does not assume a parametric form for $`G`$; Section 3
explains how it is approximated.

### Conversian respondents

Conversians, named for Converse’s (1964) account of non-ideological
belief systems, hold positions that are not organized by a single
dimension. Each item has its own probability $`\pi_j`$ of a conservative
answer, shared by every Conversian, and answers are independent across
items:

``` math
\Pr(y_{ij} = 1 \mid t_i = C) = \pi_j, \qquad
\ell_C(y_i) = \sum_{j \in O_i} \Bigl[ y_{ij} \log \pi_j
  + (1 - y_{ij}) \log (1 - \pi_j) \Bigr].
```

Because $`\pi_j`$ is shared, the Conversian component describes one
typical bundle of positions, which can be conservative on some issues
and liberal on others, rather than a private position for each
respondent. Nothing links $`\pi_j`$ to the item’s IRT parameters. The
vector $`\pi`$ is estimated and returned as `conversian_prob` in
`coef(fit)`.

### Inattentive respondents

Inattentives answer every item at random:

``` math
\Pr(y_{ij} = 1 \mid t_i = I) = \tfrac{1}{2}, \qquad
\ell_I(y_i) = m_i \log \tfrac{1}{2}.
```

This component has no free parameters, so its log-likelihood is computed
once (`inattentive_loglik()`) and reused in every iteration. It is the
special case of the Conversian model with every $`\pi_j = 1/2`$; the two
are kept separate because a fixed coin-flip component is a much more
specific claim than “some non-ideological pattern”, and the estimated
Conversian probabilities typically differ from one half on many items
(the companion vignette plots them for the 2010 module).

## 2. The mixture likelihood and posterior type probabilities

Let $`p = (p_D, p_C, p_I)`$ be the population shares of the three types,
with $`\sum_t p_t = 1`$. The likelihood of respondent $`i`$’s profile is
the mixture

``` math
L(y_i) = p_D \, L_D(y_i) + p_C \, L_C(y_i) + p_I \, L_I(y_i),
\qquad
\log L(\mathbf{y}) = \sum_{i=1}^{n} \log L(y_i),
```

where $`L_C(y_i) = \exp\{\ell_C(y_i)\}`$ and $`L_I(y_i) = 2^{-m_i}`$. By
Bayes’ rule, the posterior probability that respondent $`i`$ is of type
$`t`$ is

``` math
w_{it} = \Pr(t_i = t \mid y_i) =
  \frac{p_t \, L_t(y_i)}{p_D L_D(y_i) + p_C L_C(y_i) + p_I L_I(y_i)}.
```

These $`w_{it}`$ are the `w` matrix of a fit (columns `Downsian`,
`Conversian`, `Inattentive`),
[`classify()`](https://chrisw475.github.io/mixirt/reference/classify.md)
returns the type with the largest $`w_{it}`$, and the estimated shares
`p` are the column means of `w`. Both quantities are computed on the log
scale: the code forms $`\log p_t + \ell_t(y_i)`$ for each type (`loga`
in
[`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md)),
applies a row-wise softmax to get `w` (`softmax_rows()`), and a row-wise
log-sum-exp for $`\log L(y_i)`$ (`logsumexp_rows()`). This is
algebraically identical to the ratio formula used in the original
replication code, but it cannot overflow.

## 3. The EM algorithm in `mix_irt()`

[`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md)
alternates between updating the parameters of the three components given
the current posterior probabilities (M-step-like updates) and updating
the posterior probabilities given the parameters (the E-step), in the
manner of the EM algorithm (Dempster, Laird, and Rubin 1977). The outer
loop is short enough to show in full, lightly annotated:

``` r

w <- rdirichlet(n, alpha = prior)            # random start for the posteriors
p <- colMeans(w)                             # mixing proportions
r <- NULL                                    # IRT starting values (none yet)
inatt_lk <- inattentive_loglik(y)            # constant across iterations
for (it in seq_len(max_iter)) {
  r <- irt_qm(y, w = w[, 1], iters = inner_iter, starts = r)       # step 1
  conv <- conversian_loglik(y, w[, 2])                             # step 2
  x_draws <- sample(r$x, size = n_draws, prob = w[, 1], replace = TRUE)
  irt_lk <- irt_marg_lik(y, x_draws, r$a, r$b)                     # step 3
  loga <- cbind(log(p[1]) + irt_lk,
                log(p[2]) + conv$lk,
                log(p[3]) + inatt_lk)
  w <- softmax_rows(loga)                                          # step 4
  loglik[it] <- sum(logsumexp_rows(loga))
  p_new <- colMeans(w)                                             # step 5
  delta <- max(abs(p_new - p))
  p <- p_new
  if (it > 1 && delta < tol) { converged <- TRUE; break }          # step 6
}
```

**Initialization.** Each respondent’s posterior vector $`w_i`$ is drawn
from a Dirichlet distribution with concentration `prior`, by default
$`(5, 1, 1)`$, so most starting mass is on the Downsian type and the
starting shares $`p`$ (the column means of `w`) are about
$`(0.71, 0.14, 0.14)`$ on average. There are no starting values for the
IRT parameters; the first IRT step builds its own (Section 4).

Each outer iteration then performs six steps.

1.  **Weighted IRT step.** `irt_qm()` fits the 2PL model to all
    respondents, with respondent $`i`$ weighted by its current Downsian
    probability $`w_{iD}`$: it (approximately) maximizes
    ``` math
    Q_D(a, b, x) = \sum_{i=1}^{n} w_{iD} \, \ell_D(y_i \mid x_i)
    ```
    over the item parameters and the ideal points jointly, running
    `inner_iter` majorization iterations (Section 4) from the previous
    iteration’s $`(a, b, x)`$. Respondents who are probably not Downsian
    still receive an ideal point, but they exert little influence on the
    item parameters.

2.  **Conversian item probabilities.** `conversian_loglik()` sets each
    $`\pi_j`$ to the $`w_{iC}`$-weighted mean of the observed responses
    to item $`j`$,
    ``` math
    \hat\pi_j = \frac{\sum_{i : j \in O_i} w_{iC} \, y_{ij}}
                     {\sum_{i : j \in O_i} w_{iC}},
    ```
    which is the exact maximizer of $`\sum_i w_{iC} \, \ell_C(y_i)`$,
    and then evaluates $`\ell_C(y_i)`$ for every respondent at the new
    $`\hat\pi`$.

3.  **Monte Carlo marginal likelihood.** The Downsian population
    distribution $`G`$ is approximated by the current ideal points
    themselves, weighted by how Downsian their owners are: `n_draws`
    values $`x^{(1)}, \ldots, x^{(M)}`$ are sampled with replacement
    from $`\{\hat x_1, \ldots, \hat x_n\}`$ with probabilities
    proportional to $`w_{iD}`$. The C++ routine
    [`irt_marg_lik()`](https://chrisw475.github.io/mixirt/reference/irt_marg_lik.md)
    then computes, for every respondent,
    ``` math
    \log \hat L_D(y_i) = \log \frac{1}{M} \sum_{m=1}^{M}
      \exp\{ \ell_D(y_i \mid x^{(m)}) \}.
    ```
    The same $`M`$ draws are used for all respondents. The routine loops
    over draws, evaluates $`\sigma(a_j + b_j x^{(m)})`$ once per item
    and draw, accumulates each respondent’s log-likelihood over their
    answered items (missing cells are skipped), exponentiates, and
    averages, so its cost is proportional to $`n \times k \times M`$.

4.  **Posterior update.** The new $`w_{it}`$ are the softmax of
    $`\log p_t + \ell_t(y_i)`$ across the three types, using the mixing
    proportions from the *previous* iteration. The mixture
    log-likelihood at this point is recorded as `loglik[it]`.

5.  **Mixing proportions.**
    $`p_t \leftarrow \frac{1}{n} \sum_i w_{it}`$, the exact M-step for
    the shares.

6.  **Stopping rule.** Let $`\Delta`$ be the largest absolute change in
    any $`p_t`$ from the previous iteration. The loop stops when
    $`\Delta <`$`tol`, but only from the second iteration onward, so the
    earliest possible stop is after iteration 2. The default `tol = 0`
    can never be satisfied, so all `max_iter` iterations run, matching
    the original code, which used 30 outer iterations with 40 inner
    iterations. `converged` in the returned object records whether the
    tolerance was met.

**How this differs from textbook EM.** Three features are worth knowing
before you interpret the log-likelihood path. First, the Downsian M-step
is partial (a fixed number of majorization iterations rather than full
maximization), which makes this a generalized EM algorithm. Second, that
step maximizes the *joint* weighted likelihood, treating the ideal
points as parameters, whereas the E-step uses the *marginal* likelihood
with the ideal point integrated out; the two are linked only through the
resampling of step 3. Third, the marginal likelihood is a Monte Carlo
estimate that changes from iteration to iteration even at fixed
parameters. The recorded `loglik` is therefore a useful diagnostic but
is not guaranteed to increase at every iteration, and its final value is
noisy at the scale of the Monte Carlo error. In the example at the end
of this vignette it does increase at every step.

**Output.** After the loop,
[`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md)
returns the final ideal points and item parameters (rescaled as in
Section 5), the posterior matrix `w` from the last E-step, the shares
`p`, the Conversian probabilities from the last step 2, and the
per-iteration `loglik`.

## 4. The IRT step: quadratic majorization

`irt_qm()` fits the weighted 2PL model by the iterated-SVD algorithm of
de Leeuw (2006), a majorization (MM) method (Hunter and Lange 2004).
Write $`\eta_{ij} = a_j + b_j x_i`$ for the linear predictor and
$`p_{ij} =
\sigma(\eta_{ij})`$ for the fitted probability. Each inner iteration has
two parts: build a matrix of “working responses” from the current fit,
then solve a weighted least-squares problem exactly with an SVD.

### Why the working response is $`\eta + 4(y - p)`$

The negative log-likelihood of one Bernoulli cell as a function of its
linear predictor is

``` math
f(\eta) = -\bigl[ y \eta - \log(1 + e^{\eta}) \bigr],
\qquad
f'(\eta) = \sigma(\eta) - y,
\qquad
f''(\eta) = \sigma(\eta)\{1 - \sigma(\eta)\} \le \tfrac{1}{4}.
```

The curvature bound holds for every $`\eta`$ and is attained at
$`\eta = 0`$, so it is the tightest constant bound available. By the
quadratic upper-bound principle (Böhning and Lindsay 1988), for any
current value $`\eta^0`$ with $`p^0 = \sigma(\eta^0)`$,

``` math
f(\eta) \;\le\; f(\eta^0) + (p^0 - y)(\eta - \eta^0)
  + \tfrac{1}{8} (\eta - \eta^0)^2 .
```

Completing the square turns the right-hand side into

``` math
\tfrac{1}{8} \bigl( \eta - z \bigr)^2 + \text{const},
\qquad
z = \eta^0 + 4 \, (y - p^0),
```

so the surrogate is a parabola centered at the working response $`z`$.
The step length $`4`$ is the reciprocal of the curvature bound $`1/4`$:
it is the Newton step for the logistic loss with the Hessian replaced by
its largest possible value. Replacing $`4`$ by a larger number would
amount to assuming a curvature below $`1/4`$, and the resulting
surrogate could dip below $`f`$, destroying the monotonicity guarantee;
a smaller number would remain valid but take shorter steps. Four is the
longest step that is always safe. Because the surrogate touches $`f`$ at
$`\eta^0`$ and lies above it everywhere else, minimizing the surrogate
can never increase $`f`$, and hence never decrease the weighted
log-likelihood $`Q_D`$. Each inner iteration is a monotone ascent step.

### Solving the surrogate with a rank-one weighted PCA

Summing the cell-level surrogates with the respondent weights gives the
problem

``` math
\min_{a, b, x} \; \sum_{i=1}^{n} w_{iD} \sum_{j=1}^{k}
  \bigl( z_{ij} - a_j - b_j x_i \bigr)^2 ,
```

a weighted least-squares fit of the working-response matrix $`Z`$ by a
column offset plus a rank-one term. `wpca()` solves it exactly. With the
weights normalized to sum to one, it removes the weighted column means,
$`\bar z_j = \sum_i w_{iD} z_{ij}`$, takes the singular value
decomposition of the row-weighted centered matrix
$`\sqrt{w_{iD}} \, (z_{ij} - \bar z_j)`$, and returns

- $`a_j = \bar z_j`$, the weighted column means;
- $`b = v_1`$, the leading right singular vector, which has unit
  Euclidean norm across items;
- $`x_i = \sum_j (z_{ij} - \bar z_j) \, v_{1j}`$, the projection of
  respondent $`i`$’s centered working responses onto $`v_1`$.

Two facts make this the exact minimizer. The scores $`x_i`$ are the
least-squares solution for each row given $`b`$ (because $`\|b\| = 1`$),
and they equal $`u_{i1} d_1 / \sqrt{w_{iD}}`$ wherever the weight is
positive, which is the rank-one SVD solution for the weighted problem;
computing them as projections keeps them finite when a weight is zero.
And the weighted mean of the scores is zero because the columns were
weighted-centered, so the column offsets $`a_j`$ are the optimal
intercepts given $`(b, x)`$. Respondents with tiny weights still get a
score, but it is a passive projection that does not shape $`v_1`$.

### Missing responses and starting values

A missing cell has no likelihood contribution. In the working-response
matrix it is filled with its current fitted predictor, $`z_{ij} =
\eta^0_{ij}`$, so it adds $`\tfrac18 (\eta_{ij} - \eta^0_{ij})^2`$ to
the surrogate: a term that is zero at the current parameters and
non-negative elsewhere. The surrogate therefore still majorizes the
observed-data objective and the monotonicity argument goes through; the
practical effect is that missing cells gently hold the fit near its
previous value rather than pulling it anywhere.

On the very first outer iteration there are no starting values. The code
starts from $`\eta^0 = 0`$ (so $`p^0 = 1/2`$), which gives
$`z_{ij} = 4(y_{ij}
- \tfrac12) = \pm 2`$ for observed cells and $`0`$ for missing ones. On
later outer iterations the previous $`(a, b, x)`$ are used to build the
first working-response matrix. The inner loop always runs exactly
`inner_iter` iterations; there is no inner convergence check.

## 5. Identification

A 2PL model is identified only up to the location, scale, and sign of
the latent dimension: replacing $`x_i`$ by $`c_0 + c_1 x_i`$ and
adjusting $`(a_j, b_j)`$ accordingly leaves every fitted probability,
and therefore every posterior probability, unchanged.
[`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md)
resolves this in two places.

**Inside the algorithm.** The SVD in each inner iteration fixes the
scale by making the slope vector $`b`$ a unit vector across items, and
the location by making the weighted mean of the ideal points zero. This
is the scale on which the ideal points are resampled in step 3 and the
scale returned when `standardize = FALSE`.

**On output.** With the default `standardize = TRUE`, the ideal points
are re-expressed with mean zero and standard deviation one across *all*
retained respondents (not only Downsians), and the item parameters are
adjusted so the fitted probabilities do not change: with $`m`$ and $`s`$
the mean and standard deviation of $`\hat x`$,

``` math
x_i^{*} = \frac{\hat x_i - m}{s}, \qquad
a_j^{*} = \hat a_j + \hat b_j m, \qquad
b_j^{*} = \hat b_j s,
\qquad\text{so that}\qquad
a_j^{*} + b_j^{*} x_i^{*} = \hat a_j + \hat b_j \hat x_i .
```

Because the rescaling happens after the loop, `w`, `p`, and `loglik` are
identical whichever option you choose.

**Sign.** The sign of a singular vector is arbitrary, so without further
information larger $`x`$ may mean more liberal or more conservative
depending on the run. If `anchor` is supplied (one value per row of `y`,
missing values allowed),
[`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md)
computes its Pearson correlation with $`x`$ over complete pairs and, if
that correlation is finite and negative, flips the sign of both $`x`$
and $`b`$; the intercepts are unaffected since
$`a_j + (-b_j)(-x_i) = a_j + b_j x_i`$. Party identification coded from
Democrat to Republican is a natural anchor when items are coded $`1`$ =
conservative. The anchor is used for nothing else. If it is constant or
all missing, no flip is applied.

**Type labels.** The three components are not exchangeable, so there is
no label-switching problem of the kind that arises in mixtures of
identical distributions: the inattentive component has no parameters,
and the Downsian component is tied to the IRT structure. The
Downsian-heavy starting distribution makes sure the ideological
component is estimated in the Downsian slot from the first iteration.
The mixture likelihood can still have several local optima, so it is
good practice to compare fits from a few seeds (Section 7).

## 6. Additional Conversian groups: `mix_irt_multi()`

A single Conversian component captures one shared pattern of
non-ideological positions. The authors’ reply to Broockman and
Lauderdale asks whether a second, differently patterned Conversian group
is hiding among the respondents classified as Downsian, and answers it
with a drop-and-refit procedure that
[`mix_irt_multi()`](https://chrisw475.github.io/mixirt/reference/mix_irt_multi.md)
implements:

1.  Fit
    [`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md)
    to all respondents (round 1).
2.  Remove every respondent whose modal type, from
    [`classify()`](https://chrisw475.github.io/mixirt/reference/classify.md),
    is Conversian.
3.  Fit
    [`mix_irt()`](https://chrisw475.github.io/mixirt/reference/mix_irt.md)
    again to the remaining respondents (round 2), with the same
    arguments (including the same `seed`; `anchor` is subset to the
    active rows).
4.  Repeat until `n_conversian` rounds have been fit.

The combined posterior matrix has columns `Downsian`, `Conversian1`, …,
`Conversian<n_conversian>`, `Inattentive`. Each respondent’s row comes
from the *last* round in which they took part, and its Conversian mass
is placed in that round’s column; the other Conversian columns are zero.
So a respondent removed after round 1 keeps their round-1 Downsian,
Conversian1, and Inattentive probabilities, while everyone else carries
round-2 probabilities with Conversian mass in `Conversian2`. A
respondent who is, say, 45 percent Downsian and 40 percent Conversian in
round 1 is *not* removed (their modal type is Downsian) and is
re-estimated in round 2. The `round` element records each respondent’s
last round, `x` holds the round-1 ideal points for everyone, and `p` is
the column mean of the combined matrix, so the share of each Conversian
group is expressed relative to the full sample. If fewer than two
respondents remain before the last requested round, the function stops
early with a warning and returns the rounds it completed.

Two consequences follow from the design. Round 2 estimates a fresh set
of item parameters and Conversian probabilities on a smaller, more
ideological sample, so its ideal points are on a different scale from
round 1 (which is why the round-1 ideal points are the ones returned).
And a respondent’s `Conversian2` probability answers a conditional
question, “given that you were not modal-Conversian in round 1”, not an
unconditional one; the shares in `p`, which are taken over the full
sample, are the right summary for the population.

## 7. Practical guidance

**Seeds.** Randomness enters in two places: the Dirichlet starting
values and the `n_draws` ideal-point samples drawn in every iteration.
Passing `seed` makes a fit exactly reproducible (the caller’s random
number stream is restored afterwards). Different seeds give slightly
different results; in the 2010 CCES module, a fit with the package
defaults reproduces the archived classifications for more than 99
percent of respondents and the archived ideal points with a correlation
of 1.000, so the differences are confined to borderline respondents.
When the shares matter, fit with two or three seeds and confirm they
agree.

**`n_draws`.** The Monte Carlo approximation to the marginal likelihood
is the only approximation in the E-step. Its accuracy improves with
`n_draws` (default 1,000, as in the paper). Because the draws are
resampled from the current ideal points, the approximation converges, as
`n_draws` grows, to the exact $`w_{iD}`$-weighted average of the
likelihood over the $`n`$ current ideal points, so the gains diminish
once `n_draws` is comparable to the number of respondents. Reducing
`n_draws` speeds up step 3 linearly but makes the posterior
probabilities of respondents with unusual profiles noisier.

**Iterations.** The paper’s settings, `max_iter = 30` and
`inner_iter = 40`, are the defaults. `verbose = TRUE` prints the
log-likelihood and the shares after every iteration, which is the
easiest way to see whether they have settled. A positive `tol` (for
example `1e-3`) stops when the shares stop moving; because of the Monte
Carlo noise in step 3 a very small tolerance may never be met, in which
case the fit simply runs all `max_iter` iterations and reports
`converged = FALSE`.

**Runtime.** Per outer iteration the cost is `inner_iter` SVDs of an
$`n \times k`$ matrix for the IRT step, plus
$`n \times k \times`$`n_draws` likelihood terms in C++ for the marginal
likelihood, plus negligible vector operations. On the 2010 module (1,300
respondents, 133 items) the marginal likelihood accounts for roughly 90
percent of each iteration’s time (about 6.5 seconds at `n_draws = 1000`,
against well under a second for the 40 SVDs), and the full fit at the
defaults takes about three minutes. Runtime therefore scales close to
linearly in `max_iter`, `n_draws`, the number of respondents, and the
number of items, and only weakly in `inner_iter`. A simulated data set
with a few hundred respondents and 20 items takes a few seconds. For
very large surveys reduce `n_draws` first, then `max_iter`.

**Missing data.** `NA` responses are treated as missing at random given
type and, for Downsians, the ideal point: a missing cell contributes
nothing to $`\ell_D`$, $`\ell_C`$, or $`\ell_I`$, is skipped in the C++
marginal likelihood, and is imputed at its fitted predictor inside the
IRT step. The *number* of items a respondent answered carries no
information about their type. Two consequences deserve attention. A
respondent who answered few items has a flat posterior dominated by the
mixing proportions, so their type is essentially imputed from the
population shares. And because $`\ell_I`$ is simply
$`m_i \log \frac12`$, only the answered items can make a respondent look
inattentive. Items nobody answered are dropped (and listed in
`dropped_items`); respondents who answered nothing are dropped with a
message, and `kept_rows` marks which rows of the input survive so
results can be merged back.

**Survey weights.** The fit does not use survey weights; `p` is the
unweighted mean of the posteriors. When weights are available, weighted
shares can be computed from `w` afterwards, for example with
`apply(fit$w, 2, weighted.mean, w = weights)`. (The bundled 2010 module
has no survey weights; its `weight` column is `NA` throughout.)

**Numerical notes.** One place differs from the original code, in a way
that matters only outside the range of the 2010 module: the C++ marginal
likelihood accumulates the average over draws in log space (a running
log-sum-exp) and evaluates each item’s contribution with a numerically
stable log-sigmoid, so $`\log \hat L_D`$ is finite for any number of
items and any size of the linear predictor. The original averaged
likelihoods on the natural scale, which underflows to $`-\infty`$ once a
respondent’s log-likelihood is below about $`-745`$ under every draw,
i.e. with roughly 1,500 or more items; the softmax then set that
respondent’s Downsian probability to exactly zero whether or not they
were Downsian. On the 2010 module no draw underflows, so the estimates
are unchanged. A second boundary case is handled as in the original, on
purpose. If every respondent with Conversian weight gave the same answer
to an item, its weighted mean $`\pi_j`$ is exactly $`0`$ or $`1`$, and
the helper `vlog()` lets a contrary response contribute $`0`$ rather
than $`-\infty`$ to $`\ell_C`$, treating the item as uninformative for
that respondent. Clamping $`\pi_j`$ away from the boundary instead (to
$`10^{-12}`$, say) turns each such dissent into a penalty of about
$`28`$ nats, and with thousands of items, where the posteriors underflow
to exact zeros and the Conversian weight can rest on a handful of
respondents for an iteration or two, that penalty traps the EM in a
solution whose Conversian component holds only those few respondents (on
a simulated $`150 \times 2000`$ data set, agreement with the true types
falls from 100 to 79 percent). Treating such items as uninformative lets
the EM recover.

## Example: the log-likelihood path

The simulation below draws 300 respondents and 15 items with the default
type shares (73 percent Downsian, 22 percent Conversian, 5 percent
inattentive), fits the model for eight EM iterations, and plots the
recorded mixture log-likelihood. The true ideal points, available for
the simulated Downsians, serve as the sign anchor.

``` r

library(mixirt)
sim <- simulate_mixture(n = 300, k = 15, seed = 1)
fit <- mix_irt(sim$y, max_iter = 8, seed = 1, anchor = sim$x)
fit
#> Mixture IRT model (mixirt)
#>   300 respondents, 15 items, 8 EM iterations
#>   Estimated type shares:
#>    Downsian  Conversian Inattentive 
#>       0.740       0.204       0.056
plot(fit$loglik, type = "b", pch = 16, xlab = "EM iteration",
     ylab = "Mixture log-likelihood")
```

![](model-details_files/figure-html/example-1.png)

``` r

table(truth = sim$type, estimated = classify(fit))
#>              estimated
#> truth         Downsian Conversian Inattentive
#>   Downsian         221          4           3
#>   Conversian         3         56           3
#>   Inattentive        6          1           3
```

With only 15 items the evidence per respondent is limited, so some of
the (rare) inattentives are absorbed by the Downsian component; the
Downsian-Conversian separation, which is what the model is designed to
recover, is already sharp. The log-likelihood improves slowly over the
first few iterations, while the posteriors are still diffuse, then
accelerates as they sharpen, and is still moving at iteration 8, which
is why the defaults run 30 iterations.

## References

Böhning, D., and Lindsay, B. G. (1988). “Monotonicity of
Quadratic-Approximation Algorithms.” *Annals of the Institute of
Statistical Mathematics* 40(4): 641-663.

Converse, P. E. (1964). “The Nature of Belief Systems in Mass Publics.”
In *Ideology and Discontent*, ed. D. E. Apter. New York: Free Press.

de Leeuw, J. (2006). “Principal Component Analysis of Binary Data by
Iterated Singular Value Decomposition.” *Computational Statistics & Data
Analysis* 50(1): 21-39.

Dempster, A. P., Laird, N. M., and Rubin, D. B. (1977). “Maximum
Likelihood from Incomplete Data via the EM Algorithm.” *Journal of the
Royal Statistical Society, Series B* 39(1): 1-38.

Fowler, A., Hill, S. J., Lewis, J. B., Tausanovitch, C., Vavreck, L.,
and Warshaw, C. (2023). “Moderates.” *American Political Science Review*
117(2): 643-660. <https://doi.org/10.1017/S0003055422000818>

Fowler, A., Hill, S. J., Lewis, J. B., Tausanovitch, C., Vavreck, L.,
and Warshaw, C. (2026). “Assessing Moderation and Multidimensionality
with Mixture Models: A Reply to Broockman and Lauderdale.” Working
paper.

Hunter, D. R., and Lange, K. (2004). “A Tutorial on MM Algorithms.” *The
American Statistician* 58(1): 30-37.
