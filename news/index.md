# Changelog

## sae.projection 0.2.0

### New features

- [`ma_projection()`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md)
  gains `model_variance`, a one-sided formula giving the working model
  variance `V(e_i)` proportional to a positive variable. The working
  model is fitted with weights `w_i2 / c_i`. With `y ~ 0 + x` and
  `model_variance = ~x` this is the ratio working model of Kim & Rao
  (2012), for which `beta_hat = sum w y / sum w x` and condition (\*)
  holds without an intercept.

- New
  [`optimal_estimator()`](https://ridsonap.github.io/sae.projection/reference/optimal_estimator.md)
  computes the full-information optimal estimator of Kim & Rao (2012,
  Section 4): the Survey 1 and Survey 2 totals of the auxiliary
  variables are combined by generalized least squares, the Survey 2
  weights are calibrated (GREG) to the combined total, and domain
  estimates use the calibrated weights. The variance estimator adds the
  Survey 1 component due to the combined total to the Survey 2
  linearization variance. Deliberate deviation: the regression
  coefficient is the weighted least-squares coefficient implied by
  calibration, not the design-based `V_yx2 / V_xx2`; the two coincide
  under simple random sampling.

### Changes

- [`ma_projection()`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md)
  fits the working model with the Survey 2 weights as case weights, so
  that condition (\*) of Kim & Rao (2012),
  `sum_{A2} w_i2 (y_i - y~_i) = 0`, holds for linear and logistic
  regression with an intercept. Engines without case weight support are
  fitted unweighted with a warning.

- [`ma_projection()`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md)
  now includes the Survey 2 variance component for domains that are not
  bias-corrected: the working model is refitted on Rao-Wu bootstrap
  replicates of Survey 2 (Kim & Rao 2012, Section 3). New argument
  `var_replicates` (default 100).

- [`ma_projection()`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md)
  output gains the columns `var_proj`, `var_model` and `corrected`, and
  a `diagnostics` element with the weighted residual sum of condition
  (\*).

- The documentation is available as a pkgdown site in English and Bahasa
  Indonesia, with a getting-started guide and a case study.

- [`ma_projection()`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md)
  now warns about a model without intercept only when condition (\*)
  fails numerically, so the ratio model no longer triggers a false
  warning.
