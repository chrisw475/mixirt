#include <Rcpp.h>
#include <cmath>
#include <vector>
using namespace Rcpp;

//' Marginal log-likelihood of each response profile under the IRT model
//'
//' For every respondent, integrates the one-dimensional two-parameter
//' logistic IRT likelihood over a set of ideal-point draws \code{x}
//' (a Monte Carlo approximation to the marginal likelihood). This is the
//' "Downsian" component of the mixture and is called once per EM
//' iteration.
//'
//' The average over draws is accumulated in log space with a running
//' log-sum-exp, and each item's contribution uses a numerically stable
//' log-sigmoid, so the result stays finite for any number of items and any
//' size of the linear predictor \eqn{a_j + b_j x}. (The original code
//' averaged likelihoods on the natural scale, which underflows to
//' \code{-Inf} once every draw's log-likelihood is below about -745, i.e.
//' with roughly 1,500 or more items.) Mathematically the result equals
//' \code{log(mean(exp(ll)))}, where \code{ll} holds the conditional
//' log-likelihood of the row under each draw.
//'
//' @param y Numeric matrix of 0/1 responses (respondents in rows, items in
//'   columns). \code{NA} entries are skipped.
//' @param x Numeric vector of ideal-point draws to integrate over.
//' @param a Numeric vector of item intercepts (length \code{ncol(y)}).
//' @param b Numeric vector of item slopes (length \code{ncol(y)}).
//' @return Numeric vector of length \code{nrow(y)}: the log of the average,
//'   over the draws in \code{x}, of the likelihood of each row.
//' @keywords internal
// [[Rcpp::export]]
NumericVector irt_marg_lik(NumericMatrix y, NumericVector x,
                           NumericVector a, NumericVector b) {
  const int n = y.nrow();
  const int k = y.ncol();
  const int m = x.length();
  if (a.length() != k || b.length() != k)
    stop("`a` and `b` must have one entry per column of `y`.");
  if (m < 1) stop("`x` must contain at least one draw.");

  // Running log-sum-exp per respondent: mx is the largest draw
  // log-likelihood seen so far and s the sum of exp(ll - mx) over draws.
  NumericVector mx(n, R_NegInf);
  NumericVector s(n, 0.0);
  NumericVector row_log_lik(n);
  std::vector<double> lp1(k), lp0(k);

  for (int i = 0; i < m; i++) {
    // log sigma(eta) and log(1 - sigma(eta)) for every item at this draw,
    // written so that neither exp() overflow nor rounding of sigma(eta)
    // to exactly 0 or 1 can occur.
    for (int j = 0; j < k; j++) {
      const double eta = a[j] + b[j] * x[i];
      const double l1 = (eta >= 0) ? -std::log1p(std::exp(-eta))
                                   : eta - std::log1p(std::exp(eta));
      lp1[j] = l1;        // log P(y = 1)
      lp0[j] = l1 - eta;  // log P(y = 0) = log sigma(-eta)
    }
    for (int r = 0; r < n; r++) row_log_lik[r] = 0.0;
    for (int j = 0; j < k; j++) {
      for (int r = 0; r < n; r++) {
        if (!NumericMatrix::is_na(y(r, j)))
          row_log_lik[r] += (y(r, j) == 1) ? lp1[j] : lp0[j];
      }
    }
    for (int r = 0; r < n; r++) {
      const double ll = row_log_lik[r];
      if (ll > mx[r]) {
        s[r] = s[r] * std::exp(mx[r] - ll) + 1.0;
        mx[r] = ll;
      } else {
        s[r] += std::exp(ll - mx[r]);
      }
    }
  }
  NumericVector mlik(n);
  for (int r = 0; r < n; r++) {
    mlik[r] = mx[r] + std::log(s[r]) - std::log((double) m);
  }
  return mlik;
}
