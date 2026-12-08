# Getting Started with sae.projection

## The two-survey setting

Many statistical offices run a large survey that measures demographic
and socioeconomic characteristics, and a much smaller survey that also
measures a variable that is expensive to collect, such as income,
expenditure or a health outcome. The small survey alone gives reliable
estimates only for large domains. **sae.projection** combines the two
surveys with the model-assisted projection estimator of Kim & Rao
(2012):

- **Survey 1** (`data_proj`): a large sample with the auxiliary
  variables $`x`$ only, and weights $`w_{i1}`$.
- **Survey 2** (`data_model`): a small, independent sample with both
  $`y`$ and $`x`$, and weights $`w_{i2}`$.

The auxiliary variables must be measured in the same way in both
surveys.

## The projection estimator

A working model $`E(y \mid x) = m(x, \beta)`$ is fitted on Survey 2, and
the fitted model gives a *synthetic value*
$`\tilde y_i = m(x_i, \hat\beta)`$ for every unit of Survey 1. The
projection estimator of the total of domain $`d`$ is

``` math
\hat Y_{d,p} = \sum_{i \in A_1} w_{i1}\, \delta_i(d)\, \tilde y_i ,
```

where $`\delta_i(d) = 1`$ if unit $`i`$ belongs to domain $`d`$. Kim &
Rao (2012) show that the estimator of the population total is
asymptotically design-unbiased, whether or not the working model is
correct, if $`\hat\beta`$ satisfies

``` math
\sum_{i \in A_2} w_{i2}\{y_i - m(x_i, \hat\beta)\} = 0. \qquad (*)
```

Condition (\*) holds for linear and logistic regression with an
intercept, and for the ratio model, when the model is fitted with the
Survey 2 weights.
[`ma_projection()`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md)
therefore always fits the working model with the Survey 2 weights as
case weights. Its variance is approximately $`V_1 + V_2`$: $`V_1`$ comes
from Survey 1 and $`V_2`$ from Survey 2. Because $`n_2`$ is much smaller
than $`n_1`$, $`V_2`$ usually dominates, and it is small when the
working model predicts $`y`$ well.

For a **domain**, condition (\*) is not enough. The domain estimator is
unbiased if the residuals $`y_i - m(x_i, \beta)`$ are unrelated to
domain membership, which is a modelling assumption. When this is
doubtful, `bias_correction = TRUE` adds the weighted Survey 2 residuals
of the domain, $`\sum_{A_2} w_{i2}\delta_i(d)(y_i - \tilde y_i)`$, which
makes the domain estimator design-consistent at the price of a larger
variance.

## Data

The package ships two example surveys from one province, `df_svy22` and
`df_svy23`. Here `df_svy22` plays Survey 2 and `df_svy23` plays
Survey 1. The variable `income` of `df_svy23` is removed to make the
setting explicit.

``` r

library(sae.projection)
library(dplyr)

svy2_income <- df_svy22 |> filter(!is.na(income))
svy1_income <- df_svy23 |> filter(!is.na(income)) |> select(-income)
```

## Linear working model

``` r

lm_proj <- ma_projection(
  income ~ age + sex + edu + disability,
  cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
  domain = c("PROV", "REGENCY"),
  working_model = linear_reg(),
  data_model = svy2_income,
  data_proj = svy1_income,
  nest = TRUE
)

head(lm_proj$projection)
#>   PROV REGENCY     ypr   var_ypr   rse_ypr var_proj var_model corrected
#> 1   40       1 2160391 460277533 0.9930645  7955277 452322256     FALSE
#> 2   40       2 2157362 439162231 0.9713808  7262714 431899516     FALSE
#> 3   40       3 2155646 428069687 0.9597977  5847790 422221897     FALSE
#> 4   40       4 2159987 458553850 0.9913889  5974251 452579599     FALSE
#> 5   40       5 2160256 459282648 0.9920526  6791216 452491432     FALSE
#> 6   40       6 2157938 455889032 0.9894426  8608919 447280113     FALSE
```

The columns of `projection` are:

| Column | Meaning |
|:---|:---|
| `ypr` | Projection estimate (domain mean by default; use `summary_function = "total"` for totals) |
| `var_ypr` | Estimated variance, `var_proj + var_model` |
| `rse_ypr` | Relative standard error, in percent |
| `var_proj` | Survey 1 component, treating the synthetic values as fixed |
| `var_model` | Survey 2 component: the replication variance due to the fitted working model, or the variance of the bias correction term |
| `corrected` | Whether the bias correction was applied to the domain |

`var_model` is computed by refitting the working model on
`var_replicates` bootstrap replicates of Survey 2 (Kim & Rao, 2012,
Section 3), so running time grows with `var_replicates` (default 100).

The `diagnostics` element checks condition (\*). `rel_sum_w_resid` is
the weighted sum of the Survey 2 residuals divided by the weighted sum
of $`y`$; it should be zero up to rounding error:

``` r

lm_proj$diagnostics
#> $case_weights
#> [1] TRUE
#> 
#> $sum_w_resid
#> [1] -0.02536657
#> 
#> $rel_sum_w_resid
#> [1] -1.071549e-16
```

## Logistic working model for a binary variable

For a binary variable the projection estimator of a domain mean is an
estimated proportion. The working model is a logistic regression, and
the synthetic values are predicted probabilities.

``` r

svy2_neet <- df_svy22 |> filter(between(age, 15, 24))
svy1_neet <- df_svy23 |> filter(between(age, 15, 24)) |> select(-neet)

lr_proj <- ma_projection(
  neet ~ sex + edu + disability,
  cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
  domain = c("PROV", "REGENCY"),
  working_model = logistic_reg(),
  data_model = svy2_neet,
  data_proj = svy1_neet,
  nest = TRUE
)

head(lr_proj$projection)
#>   PROV REGENCY       ypr      var_ypr  rse_ypr     var_proj    var_model
#> 1   40       1 0.5074059 4.226615e-05 1.281271 1.298389e-06 4.096777e-05
#> 2   40       2 0.5081824 4.452261e-05 1.313018 1.512750e-06 4.300986e-05
#> 3   40       3 0.5063434 4.124105e-05 1.268293 1.021391e-06 4.021966e-05
#> 4   40       4 0.5070284 4.155015e-05 1.271318 9.858913e-07 4.056426e-05
#> 5   40       5 0.5069067 4.192390e-05 1.277329 1.432701e-06 4.049120e-05
#> 6   40       6 0.5085300 4.635327e-05 1.338824 1.615897e-06 4.473738e-05
#>   corrected
#> 1     FALSE
#> 2     FALSE
#> 3     FALSE
#> 4     FALSE
#> 5     FALSE
#> 6     FALSE
```

## Ratio working model

The ratio model $`y_i = \beta x_i + e_i`$ with $`V(e_i) \propto x_i`$
suits a variable that is roughly proportional to a positive auxiliary
variable, such as production and harvested area. Fit it with
[`linear_reg()`](https://parsnip.tidymodels.org/reference/linear_reg.html),
a formula without intercept and `model_variance = ~x`. The estimate is
$`\hat\beta = \sum_{A_2} w_{i2} y_i / \sum_{A_2} w_{i2} x_i`$, so
condition (\*) holds without an intercept, and the projection estimator
of the total equals the classical ratio estimator
$`\hat X_1 \hat Y_2 / \hat X_2`$.

``` r

ratio_proj <- ma_projection(
  income ~ 0 + age,
  cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
  domain = c("PROV", "REGENCY"),
  working_model = linear_reg(),
  data_model = svy2_income,
  data_proj = svy1_income,
  model_variance = ~age,
  nest = TRUE
)

head(ratio_proj$projection)
#>   PROV REGENCY     ypr    var_ypr  rse_ypr   var_proj var_model corrected
#> 1   40       1 2110287 3223943495 2.690619 2776646695 447296800     FALSE
#> 2   40       2 2163972 3236593646 2.629011 2766249181 470344465     FALSE
#> 3   40       3 2094920 2749065942 2.502794 2308259635 440806307     FALSE
#> 4   40       4 2123639 3054393771 2.602447 2601418879 452974893     FALSE
#> 5   40       5 2257386 3094641188 2.464332 2582812595 511828593     FALSE
#> 6   40       6 2216103 2970032496 2.459182 2476753454 493279043     FALSE
ratio_proj$diagnostics$rel_sum_w_resid
#> [1] 1.092948e-16
```

## Bias correction for domains

``` r

bc_proj <- ma_projection(
  income ~ age + sex + edu + disability,
  cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
  domain = c("PROV", "REGENCY"),
  working_model = linear_reg(),
  data_model = svy2_income,
  data_proj = svy1_income,
  bias_correction = TRUE,
  nest = TRUE
)

head(bc_proj$projection)
#>   PROV REGENCY     ypr      var_ypr   rse_ypr var_proj    var_model corrected
#> 1   40       1 2355159 112783710650 14.259454  7955277 112775755373      TRUE
#> 2   40       2 2153705  14049162361  5.503500  7262714  14041899646      TRUE
#> 3   40       3 2085623   9735203455  4.730824  5847790   9729355665      TRUE
#> 4   40       4 2188948  12528515621  5.113453  5974251  12522541369      TRUE
#> 5   40       5 2140072  22781005070  7.052744  6791216  22774213854      TRUE
#> 6   40       6 2064045  10227615375  4.899683  8608919  10219006456      TRUE
```

The corrected estimates are design-consistent for every domain sampled
in Survey 2, but their variance depends on the Survey 2 sample size of
the domain. Domains without Survey 2 sample keep the uncorrected
estimate, with a warning and `corrected = FALSE`. The [case
study](https://ridsonap.github.io/sae.projection/articles/case-study.md)
shows when the correction is worth its variance.

## Machine learning working models

Any `parsnip` model can be the working model. Parameters marked with
[`tune()`](https://hardhat.tidymodels.org/reference/tune.html) are
chosen by cross-validation on Survey 2 (`cv_folds`, `tuning_grid`,
`model_metric`).

``` r

library(bonsai)

lgbm_model <- boost_tree(
  mtry = tune(), trees = tune(), min_n = tune(),
  tree_depth = tune(), learn_rate = tune(),
  engine = "lightgbm"
)

lgbm_proj <- ma_projection(
  neet ~ sex + edu + disability,
  cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
  domain = c("PROV", "REGENCY"),
  working_model = lgbm_model,
  data_model = svy2_neet,
  data_proj = svy1_neet,
  cv_folds = 3,
  tuning_grid = 5,
  nest = TRUE
)
```

Machine learning models do not satisfy condition (\*) in general, so the
projection estimator can be design-biased even for the total. Check
`diagnostics$rel_sum_w_resid` and prefer `bias_correction = TRUE` with
these models. Engines that do not support case weights are fitted
without the survey weights, with a warning.

## The optimal estimator

Kim & Rao (2012, Section 4) also give a full-information estimator. The
totals of $`x`$ from both surveys are combined by generalized least
squares,

``` math
\tilde X_{opt} = \hat X_2 + K(\hat X_1 - \hat X_2), \qquad K = V_2 (V_1 + V_2)^{-1},
```

and the Survey 2 weights are calibrated to $`\tilde X_{opt}`$. Domain
estimates use the calibrated Survey 2 weights, so they are computed only
from the Survey 2 sample of the domain.

``` r

opt <- optimal_estimator(
  income ~ age + sex + edu + disability,
  cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
  domain = "PROV",
  data_model = svy2_income,
  data_proj = svy1_income,
  nest = TRUE
)

opt$estimate
#>   PROV    yopt  var_yopt  rse_yopt var_survey1 var_survey2 n_model
#> 1   40 2157365 449033629 0.9822358    18755.78   449014873   42612
opt$x_hat
#>                             term     x_hat1     x_hat2      x_opt
#> 1                    (Intercept)  117019369  109735499  109784924
#> 2                            age 6607311664 6212497757 6208062542
#> 3                            sex  175579024  164437109  164595092
#> 4 eduElementary school and below   38919053   36539631   36556817
#> 5          edumiddle-high school   38818161   36092537   36210074
#> 6                     disability   58699572   55067260   55085763
```

## Which estimator?

| Goal | Recommended estimator |
|:---|:---|
| Small domains, good working model | [`ma_projection()`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md) |
| Small domains, working model may miss domain effects | `ma_projection(bias_correction = TRUE)` |
| Population total or large domains | [`optimal_estimator()`](https://ridsonap.github.io/sae.projection/reference/optimal_estimator.md), or [`ma_projection()`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md) with domain = the whole population |
| Many candidate predictors, nonlinear relations | [`ma_projection()`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md) with a machine learning model and `bias_correction = TRUE` |

## Reference

Kim, J. K., & Rao, J. N. K. (2012). Combining data from two independent
surveys: a model-assisted approach. *Biometrika*, 99(1), 85–100.
<https://doi.org/10.1093/biomet/asr063>
