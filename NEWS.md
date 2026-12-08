# sae.projection (development version)

## New features

* `ma_projection()` gains `model_variance`, a one-sided formula giving the
  working model variance `V(e_i)` proportional to a positive variable. The
  working model is fitted with weights `w_i2 / c_i`. With `y ~ 0 + x` and
  `model_variance = ~x` this is the ratio working model of Kim & Rao (2012),
  for which `beta_hat = sum w y / sum w x` and condition (*) holds without an
  intercept.

* New `optimal_estimator()` computes the full-information optimal estimator
  of Kim & Rao (2012, Section 4): the Survey 1 and Survey 2 totals of the
  auxiliary variables are combined by generalized least squares, the Survey 2
  weights are calibrated (GREG) to the combined total, and domain estimates
  use the calibrated weights. The variance estimator adds the Survey 1
  component due to the combined total to the Survey 2 linearization variance.
  Deliberate deviation: the regression coefficient is the weighted
  least-squares coefficient implied by calibration, not the design-based
  `V_yx2 / V_xx2`; the two coincide under simple random sampling.

## Changes

* `ma_projection()` now warns about a model without intercept only when
  condition (*) fails numerically, so the ratio model no longer triggers a
  false warning.
