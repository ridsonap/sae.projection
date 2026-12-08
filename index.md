# sae.projection: Small Area Estimation by Combining Two Independent Surveys

**sae.projection** produces small area estimates by combining two
independent surveys with the model-assisted projection estimator of Kim
& Rao (2012). It is built for a common situation in official statistics:
a large survey measures many auxiliary variables but not the variable of
interest, while a much smaller survey measures both.

------------------------------------------------------------------------

## The Two-Survey Setting

|  | Survey 1 (`data_proj`) | Survey 2 (`data_model`) |
|:---|:---|:---|
| Sample size | Large | Small |
| Auxiliary variables `x` | Observed | Observed |
| Variable of interest `y` | Not observed | Observed |
| Role | Domain estimates come from it | Fits the working model |

The projection estimator works in three steps:

1.  Fit a working model `E(y | x) = m(x, beta)` on Survey 2, using the
    Survey 2 weights.
2.  Predict `y` for every unit of Survey 1 from its own `x` (the
    *synthetic values*).
3.  Aggregate the synthetic values to the domains with the Survey 1
    weights.

Because the domain estimates use the large Survey 1 sample, they are far
more precise than direct estimates from Survey 2. Kim & Rao (2012) show
that the estimator of the total stays design-unbiased even when the
working model is wrong, as long as the fitted model satisfies
`sum over Survey 2 of w * (y - y_hat) = 0`. Linear, logistic and ratio
models fitted with survey weights satisfy this condition.

------------------------------------------------------------------------

## Why sae.projection?

- **Model-assisted, not model-dependent**: the working model is fitted
  with the Survey 2 weights, so the estimator of the total is
  design-unbiased whether or not the model holds. The `diagnostics`
  element reports the condition of Kim & Rao (2012).
- **Any working model**: linear, logistic and ratio models, or any
  `parsnip` model such as random forest, LightGBM or XGBoost, with
  cross-validated tuning.
- **Honest variance**: the variance includes the uncertainty of the
  fitted working model (replication variance of Kim & Rao, 2012, Section
  3), not only the Survey 1 sampling variance.
- **Bias correction for domains**: `bias_correction = TRUE` adds the
  weighted Survey 2 residuals of each domain, which protects domain
  estimates against a working model that misses domain effects.
- **Optimal estimator as a benchmark**:
  [`optimal_estimator()`](https://ridsonap.github.io/sae.projection/reference/optimal_estimator.md)
  implements the full-information estimator of Kim & Rao (2012, Section
  4).

------------------------------------------------------------------------

## Main Functions

| Function | Estimator | Typical use |
|:---|:---|:---|
| [`ma_projection()`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md) | Projection estimator with any working model | Domain (small area) estimates |
| [`optimal_estimator()`](https://ridsonap.github.io/sae.projection/reference/optimal_estimator.md) | Full-information optimal estimator | Totals, large domains, benchmark |
| [`projection_randomforest()`](https://ridsonap.github.io/sae.projection/reference/projection_randomforest.md) | Projection estimator with random forest and feature selection | Many candidate predictors |

------------------------------------------------------------------------

## Installation

Install the released version from CRAN:

``` r

install.packages("sae.projection")
```

or the development version from GitHub:

``` r

# install.packages("pak")
pak::pak("ridsonap/sae.projection")
```

------------------------------------------------------------------------

## Quick Start

``` r

library(sae.projection)
library(dplyr)

svy2 <- df_svy22 |> filter(!is.na(income))  # Survey 2: y and x
svy1 <- df_svy23 |> filter(!is.na(income))  # Survey 1: x only

fit <- ma_projection(
  income ~ age + sex + edu + disability,
  cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
  domain = c("PROV", "REGENCY"),
  working_model = linear_reg(),
  data_model = svy2,
  data_proj = svy1,
  nest = TRUE
)

fit$projection    # estimate, variance and RSE for each domain
fit$diagnostics   # condition of Kim & Rao (2012)
```

------------------------------------------------------------------------

## Documentation

- [Getting Started with
  sae.projection](https://ridsonap.github.io/sae.projection/articles/ma_projection.md):
  the method, the working models, reading the output and choosing
  between the estimators.
- [Case Study: Kabupaten Expenditure from Two
  Surveys](https://ridsonap.github.io/sae.projection/articles/case-study.md):
  a simulated population with known true values, comparing direct,
  projection, bias-corrected and optimal estimates.
- [Function
  reference](https://ridsonap.github.io/sae.projection/reference/index.md).
- The whole site is also available in Bahasa Indonesia: use the language
  menu in the navigation bar.

------------------------------------------------------------------------

## Reference

Kim, J. K., & Rao, J. N. K. (2012). Combining data from two independent
surveys: a model-assisted approach. *Biometrika*, 99(1), 85–100.
<https://doi.org/10.1093/biomet/asr063>
