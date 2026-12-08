# Model-Assisted Projection Estimator

The function addresses the problem of combining information from two or
more independent surveys, a common challenge in survey sampling. It
focuses on cases where:  

- **Survey 1:** A large sample collects only auxiliary information.

- **Survey 2:** A much smaller sample collects both the variables of
  interest and the auxiliary variables.

The function implements a model-assisted projection estimation method
based on a working model. The working models that can be used include
several machine learning models that can be seen in the details section.

## Usage

``` r
ma_projection(
  formula,
  cluster_ids,
  weight,
  strata = NULL,
  domain,
  summary_function = "mean",
  working_model,
  data_model,
  data_proj,
  model_metric = NULL,
  cv_folds = 3,
  tuning_grid = 10,
  parallel_over = "resamples",
  cores = NULL,
  seed = 1,
  bias_correction = FALSE,
  var_replicates = 100,
  return_yhat = FALSE,
  model_variance = NULL,
  ...
)
```

## Arguments

- formula:

  A model formula. All variables used must exist in both `data_model`
  and `data_proj`.

- cluster_ids:

  Column name (character) or formula specifying cluster identifiers from
  highest to lowest level. Use `~0` or `~1` if there are no clusters.

- weight:

  Column name in `data_proj` (and `data_model`) representing the survey
  weights.

- strata:

  Column name for stratification; use `NULL` if no strata are used.

- domain:

  Character vector or formula specifying domain variable names. Must be
  present in `data_proj`.

- summary_function:

  A function to compute domain-level estimates (default: `"mean"`,
  `"total"`, `"variance"`).

- working_model:

  A parsnip model object specifying the working model (see `@details`).

- data_model:

  Data frame (small sample, Survey 2) containing both target and
  auxiliary variables.

- data_proj:

  Data frame (large sample, Survey 1) containing auxiliary variables and
  domain variables.

- model_metric:

  A
  [`yardstick::metric_set()`](https://yardstick.tidymodels.org/reference/metric_set.html)
  function, or `NULL` to use default metrics.

- cv_folds:

  Number of folds for k-fold cross-validation.

- tuning_grid:

  Either a data frame with tuning parameters or a positive integer
  specifying the number of grid search candidates.

- parallel_over:

  Specifies parallelization mode: `"resamples"`, `"everything"`, or
  `NULL`.

- cores:

  Integer specifying number of cores for parallel execution. If `NULL`,
  defaults to at most 2 cores.

- seed:

  Integer seed for reproducibility.

- bias_correction:

  Logical; if `TRUE`, adds the domain-level bias correction
  \\\sum\_{A_2} w\_{i2}\delta_i(d)(y_i - \tilde{y}\_i)\\ from Survey 2
  for domains sampled in `data_model`. If `FALSE` (default), uses the
  pure projection estimator \\\hat{Y}\_{d,p} = \sum\_{A_1}
  w\_{i1}\delta_i(d)\tilde{y}\_i\\ of Kim & Rao (2012).

- var_replicates:

  Number of bootstrap replicates of Survey 2 used to estimate the
  variance of uncorrected projection estimates due to estimating the
  working model (see `@details`). Each replicate refits the working
  model, so computing time grows linearly with this number.

- return_yhat:

  Logical; if `TRUE`, returns survey estimates of the target variable
  from `data_model`.

- model_variance:

  One-sided formula with a single positive variable \\c_i\\, giving the
  working model variance \\V(e_i) \propto c_i\\, or `NULL` (default) for
  constant variance. The working model is then fitted with weights
  \\w\_{i2}/c_i\\. Use `income ~ 0 + x` with `model_variance = ~x` for
  the ratio model of Kim & Rao (2012); see `@details`. Only for
  regression working models whose engine supports case weights.

- ...:

  Additional arguments passed to
  [`svydesign`](https://rdrr.io/pkg/survey/man/svydesign.html).

## Value

A list containing:

- working_model:

  The extracted fit engine from the final workflow.

- model:

  Alias for `working_model`.

- prediction:

  A vector of predicted values or probabilities on `data_proj`.

- projection:

  A data frame with domain-level estimates.

&nbsp;

- `domain` – Domain identifier(s).

- `ypr` – Projection estimator results for each domain.

- `var_ypr` – Estimated variance of the projection estimator,
  `var_proj + var_model`.

- `rse_ypr` – Relative standard error (in \\

- `var_proj` – Variance component from Survey 1, treating the synthetic
  values as fixed.

- `var_model` – Variance component from Survey 2: the linearization
  variance of the bias correction term for corrected domains, or the
  replication variance due to the working model for uncorrected domains.

- `corrected` – Whether the bias correction was applied to the domain.

&nbsp;

- df_result:

  Alias for `projection`.

- diagnostics:

  A list with `case_weights` (whether the working model was fitted with
  survey weights), `sum_w_resid` (\\\sum\_{A_2} w\_{i2}(y_i -
  \tilde{y}\_i)\\) and `rel_sum_w_resid` (the same divided by
  \\\sum\_{A_2} w\_{i2} y_i\\). Kim & Rao (2012) require
  `sum_w_resid = 0` for the projection estimator to be
  design-consistent.

- return_yhat:

  (Optional) Survey estimates of the target variable from `data_model`,
  present when `return_yhat = TRUE`.

## Details

The following working models are supported via the parsnip interface:

- [`linear_reg()`](https://parsnip.tidymodels.org/reference/linear_reg.html)
  – Linear regression

- [`logistic_reg()`](https://parsnip.tidymodels.org/reference/logistic_reg.html)
  – Logistic regression

- `linear_reg(engine = "stan")` – Bayesian linear regression

- `logistic_reg(engine = "stan")` – Bayesian logistic regression

- [`poisson_reg()`](https://parsnip.tidymodels.org/reference/poisson_reg.html)
  – Poisson regression

- [`decision_tree()`](https://parsnip.tidymodels.org/reference/decision_tree.html)
  – Decision tree

- [`nearest_neighbor()`](https://parsnip.tidymodels.org/reference/nearest_neighbor.html)
  – k-Nearest Neighbors (k-NN)

- `naive_bayes()` – Naive Bayes classifier

- [`mlp()`](https://parsnip.tidymodels.org/reference/mlp.html) –
  Multi-layer perceptron (neural network)

- [`svm_linear()`](https://parsnip.tidymodels.org/reference/svm_linear.html)
  – Support vector machine with linear kernel

- [`svm_poly()`](https://parsnip.tidymodels.org/reference/svm_poly.html)
  – Support vector machine with polynomial kernel

- [`svm_rbf()`](https://parsnip.tidymodels.org/reference/svm_rbf.html) –
  Support vector machine with radial basis function (RBF) kernel

- [`bag_tree()`](https://parsnip.tidymodels.org/reference/bag_tree.html)
  – Bagged decision tree

- [`bart()`](https://parsnip.tidymodels.org/reference/bart.html) –
  Bayesian Additive Regression Trees (BART)

- `rand_forest(engine = "ranger")` – Random forest (via ranger)

- `rand_forest(engine = "aorsf")` – Accelerated oblique random forest
  (AORF; Jaeger et al. 2022, 2024)

- `boost_tree(engine = "lightgbm")` – Gradient boosting (LightGBM)

- `boost_tree(engine = "xgboost")` – Gradient boosting (XGBoost)

For a complete list of supported models and engines, see [Tidy Modeling
With R](https://www.tmwr.org/pre-proc-table).

**Survey weights.** The working model is fitted with the Survey 2
weights as case weights. For linear and logistic regression with an
intercept this solves \\\sum\_{A_2} w\_{i2} x_i \\y_i - m(x_i; \beta)\\
= 0\\, which implies condition \\\sum\_{A_2} w\_{i2}\\y_i - m(x_i;
\hat\beta)\\ = 0\\ of Kim & Rao (2012) under which the projection
estimator is design-consistent for the total. Engines without case
weight support are fitted unweighted with a warning. Machine learning
models generally do not satisfy the condition; check `diagnostics` and
consider `bias_correction = TRUE`.

**Ratio model.** Kim & Rao (2012) list the linear, logistic and ratio
working models as models satisfying condition (*). The ratio model \\y_i
= \beta x_i + e_i\\ with \\V(e_i) \propto x_i\\ is fitted with
[`linear_reg()`](https://parsnip.tidymodels.org/reference/linear_reg.html),
the formula `y ~ 0 + x` and `model_variance = ~x`. Weighted least
squares with weights \\w\_{i2}/x_i\\ gives \\\hat\beta = \sum\_{A_2}
w\_{i2} y_i / \sum\_{A_2} w\_{i2} x_i\\, which solves \\\sum\_{A_2}
w\_{i2}(y_i - \beta x_i) = 0\\, so condition (*) holds without an
intercept and the projection estimator of the total is the classical
ratio estimator \\\hat X_1 \hat Y_2 / \hat X_2\\. In general, condition
(\*) holds when \\c_i\\ is a linear combination of the predictors.

**Variance estimation.** Following Kim & Rao (2012), the variance has a
Survey 1 component and an independent Survey 2 component. For
bias-corrected domains the Survey 2 component is the linearization
variance of \\\sum\_{A_2} w\_{i2}\delta_i(d)\hat{e}\_i\\. For
uncorrected domains (`bias_correction = FALSE`, domains not sampled in
Survey 2, or domains absent from `data_model`) it is the replication
variance of Section 3 of Kim & Rao (2012): the working model is refitted
on `var_replicates` Rao-Wu bootstrap replicates of Survey 2 (\\n_h - 1\\
PSUs drawn with replacement per stratum) and the resulting projection
estimates are compared with the full-sample estimate. The variance of an
uncorrected domain estimate does not include its design bias when the
working model does not hold in the domain.

## References

1.  Kim, J. K., & Rao, J. N. (2012). Combining data from two independent
    surveys: a model-assisted approach. Biometrika, 99(1), 85-100.

## Examples

``` r
if (FALSE) { # \dontrun{
library(sae.projection)
library(dplyr)
library(bonsai)

df_svy22_income <- df_svy22 %>% filter(!is.na(income))
df_svy23_income <- df_svy23 %>% filter(!is.na(income))

# Linear regression
lm_proj <- ma_projection(
  income ~ age + sex + edu + disability,
  cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
  domain = c("PROV", "REGENCY"),
  working_model = linear_reg(),
  data_model = df_svy22_income,
  data_proj = df_svy23_income,
  nest = TRUE
)

df_svy22_neet <- df_svy22 %>%
     filter(between(age, 15, 24))
df_svy23_neet <- df_svy23 %>%
     filter(between(age, 15, 24))

# Ratio model: income ~ beta * age with V(e) proportional to age
ratio_proj <- ma_projection(
  income ~ 0 + age,
  cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
  domain = c("PROV", "REGENCY"),
  working_model = linear_reg(),
  data_model = df_svy22_income,
  data_proj = df_svy23_income,
  model_variance = ~age,
  nest = TRUE
)

# Logistic regression
lr_proj <- ma_projection(
  formula = neet ~ sex + edu + disability,
  cluster_ids = "PSU",
  weight = "WEIGHT",
  strata = "STRATA",
  domain = c("PROV", "REGENCY"),
  working_model = logistic_reg(),
  data_model = df_svy22_neet,
  data_proj = df_svy23_neet,
  nest = TRUE
)
} # }
```
