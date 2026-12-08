# Optimal Estimator Using Full Information from Two Independent Surveys

Computes the full-information optimal estimator of Kim & Rao (2012,
Section 4) for the same two-survey setting as
[`ma_projection`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md):

- **Survey 1:** a large sample with the auxiliary variables \\x\\ only
  (`data_proj`).

- **Survey 2:** a small sample with both \\y\\ and \\x\\ (`data_model`).

The totals of \\x\\ estimated from both surveys are combined by
generalized least squares, and the Survey 2 weights are calibrated to
the combined total. Unlike the projection estimator, the optimal
estimator is computed on Survey 2, so it is mainly useful for the
population total or large domains, and as a benchmark for
[`ma_projection`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md).

## Usage

``` r
optimal_estimator(
  formula,
  cluster_ids,
  weight,
  strata = NULL,
  domain = NULL,
  summary_function = "mean",
  data_model,
  data_proj,
  ...
)
```

## Arguments

- formula:

  A model formula `y ~ x1 + x2 + ...`. The response must exist in
  `data_model`; the auxiliary variables must exist in both `data_model`
  and `data_proj` and be measured in the same way.

- cluster_ids:

  Column name (character) or formula specifying cluster identifiers from
  highest to lowest level. Use `~0` or `~1` if there are no clusters.

- weight:

  Column name in `data_proj` and `data_model` representing the survey
  weights.

- strata:

  Column name for stratification; use `NULL` if no strata are used.

- domain:

  Character vector or formula specifying domain variable names in
  `data_model`, or `NULL` (default) for the whole population.

- summary_function:

  `"mean"` (default) or `"total"`.

- data_model:

  Data frame (small sample, Survey 2) containing both target and
  auxiliary variables.

- data_proj:

  Data frame (large sample, Survey 1) containing the auxiliary
  variables.

- ...:

  Additional arguments passed to
  [`svydesign`](https://rdrr.io/pkg/survey/man/svydesign.html).

## Value

A list containing:

- estimate:

  A data frame with the domain variable(s), if any, and

  - `yopt` – Optimal estimate.

  - `var_yopt` – Estimated variance, `var_survey1 + var_survey2`.

  - `rse_yopt` – Relative standard error (in \\

  - `var_survey1` – Variance component due to \\\hat X_1\\.

  - `var_survey2` – Variance component from Survey 2.

  - `n_model` – Number of Survey 2 observations in the domain.

- x_opt:

  Named vector \\\tilde X\_{opt}\\ of combined totals of the model
  matrix columns.

- x_hat:

  Data frame with \\\hat X_1\\, \\\hat X_2\\ and \\\tilde X\_{opt}\\.

- weights:

  Calibrated weights \\w^\*\_{i2}\\ for the rows of `data_model`.

## Details

Let \\\hat X_1\\ and \\\hat X_2\\ be the Horvitz-Thompson estimators of
the total of the model matrix columns from Survey 1 and Survey 2, with
design variances \\V_1\\ and \\V_2\\. Since the surveys are independent,
the generalized least squares combination is \$\$\tilde X\_{opt} = \hat
X_2 + K(\hat X_1 - \hat X_2), \quad K = V_2 (V_1 + V_2)^{-1},\$\$ which
for a scalar \\x\\ equals \\(V\_{xx2}\hat X_1 + V\_{xx1}\hat
X_2)/(V\_{xx1} + V\_{xx2})\\ of Kim & Rao (2012). \\K\\ uses the
estimated variances, and a generalized inverse is used when \\V_1 +
V_2\\ is singular (for example, when both surveys reproduce the same
population size exactly).

The Survey 2 weights are calibrated to \\\tilde X\_{opt}\\ with the
linear (GREG) distance, \\w^\*\_{i2} = w\_{i2}\\1 + x_i' T^{-1}(\tilde
X\_{opt} - \hat X_2)\\\\ with \\T = \sum\_{A_2} w\_{i2} x_i x_i'\\, and
the estimator of a domain total is \\\hat Y^\*\_d = \sum\_{A_2}
w^\*\_{i2}\delta_i(d) y_i\\, as in Kim & Rao (2012). The domain
estimates add up to the estimate of the total. Calibration uses the
weighted regression coefficient \\T^{-1}\sum\_{A_2} w\_{i2}x_i y_i\\
instead of the design-based coefficient \\V\_{yx2}V\_{xx2}^{-1}\\ of the
optimal estimator; the two coincide under simple random sampling. Domain
means are \\\hat Y^\*\_d / \sum\_{A_2} w^\*\_{i2}\delta_i(d)\\.

**Variance estimation.** Linearization gives \\\hat Y^\*\_d \approx \hat
X_1' g_d + \sum\_{A_2} w\_{i2} z\_{id}\\ with \\g_d = K' B_d\\, \\B_d =
T^{-1}\sum\_{A_2} w\_{i2} x_i \delta_i(d) y_i\\ and \\z\_{id} =
\delta_i(d) y_i - x_i' g_d\\. The variance estimator is \\g_d' V_1 g_d +
v_2(z\_{id})\\, where the first term (`var_survey1`) comes from Survey 1
and the second (`var_survey2`) is the design variance of a Survey 2
total. For domain means, \\y_i\\ is replaced by \\y_i - \hat{\bar
Y}\_d\\ and the variance is divided by \\(\sum\_{A_2}
w^\*\_{i2}\delta_i(d))^2\\.

Domains not sampled in Survey 2 have no estimate; use
[`ma_projection`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md)
for them.

## References

1.  Kim, J. K., & Rao, J. N. (2012). Combining data from two independent
    surveys: a model-assisted approach. Biometrika, 99(1), 85-100.

2.  Hidiroglou, M. (2001). Double sampling. Survey Methodology, 27,
    143-154.

## Examples

``` r
if (FALSE) { # \dontrun{
library(sae.projection)

df_svy22_income <- df_svy22[!is.na(df_svy22$income), ]
df_svy23_income <- df_svy23[!is.na(df_svy23$income), ]

opt <- optimal_estimator(
  income ~ age + sex + edu + disability,
  cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
  domain = "PROV",
  data_model = df_svy22_income,
  data_proj = df_svy23_income,
  nest = TRUE
)
opt$estimate
} # }
```
