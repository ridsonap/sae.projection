# Case Study: Kabupaten Expenditure from Two Surveys

This case study estimates the mean household expenditure per capita of
40 kabupaten (districts). A large survey measures household
characteristics but not expenditure; a small survey measures both.
Because the data are simulated, the true kabupaten means are known and
every estimator can be compared with them.

``` r

library(sae.projection)
library(dplyr)
library(ggplot2)
```

## A population with known truth

The population has 40 kabupaten with 3,000 to 8,000 households each.
Expenditure per capita (in thousand rupiah) depends on years of
schooling of the household head, household size, urban status and a
kabupaten-level covariate `ntl` (for example a night-time light index).
Each kabupaten also has its own effect `v` that **no covariate
explains**, as in real data.

``` r

set.seed(20240101)
D <- 40
kab <- data.frame(
  kab = sprintf("K%02d", 1:D),
  N_d = sample(3000:8000, D, replace = TRUE),
  ntl = round(rnorm(D), 2),
  v = rnorm(D, sd = 40)
)
pop <- kab[rep(1:D, kab$N_d), ]
N <- nrow(pop)
pop$urban <- rbinom(N, 1, plogis(-0.3 + 0.8 * pop$ntl))
pop$school <- pmin(pmax(round(rnorm(N, 8 + 2 * pop$urban + 0.5 * pop$ntl, 3)), 0), 18)
pop$hhsize <- pmax(1, rpois(N, 3.5 - 0.4 * pop$urban))
pop$exp <- 300 + 40 * pop$school - 30 * pop$hhsize + 120 * pop$urban +
  60 * pop$ntl + pop$v + rnorm(N, sd = 200)

truth <- pop |> group_by(kab) |> summarise(truth = mean(exp))
```

## Two independent surveys

Both surveys are stratified by kabupaten with simple random sampling of
households. Survey 1 takes 400 households per kabupaten and does not
record expenditure; Survey 2 takes only 15.

``` r

draw <- function(n_d) {
  idx <- unlist(lapply(split(seq_len(N), pop$kab), function(i) sample(i, n_d)))
  s <- pop[idx, c("kab", "N_d", "ntl", "urban", "school", "hhsize", "exp")]
  s$w <- s$N_d / n_d
  s
}
svy1 <- draw(400) |> select(-exp)   # large survey, no expenditure
svy2 <- draw(15)                     # small survey with expenditure
c(n1 = nrow(svy1), n2 = nrow(svy2))
#>    n1    n2 
#> 16000   600
```

## Four estimators

**Direct estimator** from Survey 2 alone:

``` r

des2 <- survey::svydesign(ids = ~1, strata = ~kab, weights = ~w, data = svy2)
direct <- survey::svyby(~exp, ~kab, des2, survey::svymean)
```

**Projection estimator** with a linear working model, and the same with
**bias correction**:

``` r

fm <- exp ~ school + hhsize + urban + ntl

proj <- ma_projection(
  fm, cluster_ids = ~1, weight = "w", strata = "kab", domain = "kab",
  working_model = linear_reg(), data_model = svy2, data_proj = svy1
)

proj_bc <- ma_projection(
  fm, cluster_ids = ~1, weight = "w", strata = "kab", domain = "kab",
  working_model = linear_reg(), data_model = svy2, data_proj = svy1,
  bias_correction = TRUE
)

proj$diagnostics$rel_sum_w_resid
#> [1] 1.559518e-16
```

**Optimal estimator** of Kim & Rao (2012, Section 4):

``` r

opt <- optimal_estimator(
  fm, cluster_ids = ~1, weight = "w", strata = "kab", domain = "kab",
  data_model = svy2, data_proj = svy1
)
```

## Comparison with the truth

``` r

results <- bind_rows(
  tibble(kab = direct$kab, estimator = "Direct", est = direct$exp, se = direct$se),
  tibble(kab = proj$projection$kab, estimator = "Projection",
         est = proj$projection$ypr, se = sqrt(proj$projection$var_ypr)),
  tibble(kab = proj_bc$projection$kab, estimator = "Projection, bias-corrected",
         est = proj_bc$projection$ypr, se = sqrt(proj_bc$projection$var_ypr)),
  tibble(kab = opt$estimate$kab, estimator = "Optimal",
         est = opt$estimate$yopt, se = sqrt(opt$estimate$var_yopt))
) |>
  left_join(truth, by = "kab") |>
  mutate(estimator = factor(estimator, levels = unique(estimator)))

summary_tab <- results |>
  group_by(estimator) |>
  summarise(
    `Mean absolute relative error (%)` = 100 * mean(abs(est / truth - 1)),
    `Mean RSE (%)` = 100 * mean(se / est),
    `95% interval covers the truth (%)` = 100 * mean(abs(est - truth) < 1.96 * se)
  )
knitr::kable(rename(summary_tab, Estimator = estimator), digits = 1)
```

| Estimator | Mean absolute relative error (%) | Mean RSE (%) | 95% interval covers the truth (%) |
|:---|---:|---:|---:|
| Direct | 9.7 | 11.6 | 90.0 |
| Projection | 5.8 | 2.6 | 47.5 |
| Projection, bias-corrected | 7.6 | 9.2 | 90.0 |
| Optimal | 9.9 | 11.7 | 90.0 |

``` r

ggplot(results, aes(truth, est)) +
  geom_abline(colour = "grey50", linetype = "dashed") +
  geom_pointrange(aes(ymin = est - 1.96 * se, ymax = est + 1.96 * se), size = 0.2) +
  facet_wrap(~estimator) +
  labs(x = "True kabupaten mean", y = "Estimate with 95% interval") +
  theme_minimal()
```

![Estimates of the 40 kabupaten means against the true means for the
four estimators. Projection estimates lie close to the diagonal with
narrow intervals; direct and optimal estimates scatter
widely.](case-study_files/figure-html/plot-1.png)

## What the results show

- **The direct estimator** is unbiased but imprecise: with 15 households
  per kabupaten its mean RSE is 11.6%.
- **The projection estimator** has the smallest error (5.8% against 9.7%
  for the direct estimator) and a mean RSE of only 2.6%. But its
  intervals cover the truth for only 48% of the kabupaten. The kabupaten
  effect `v` is not in the working model, so each projection estimate
  carries a design bias that the variance does not measure. Kim &
  Rao (2012) warn about exactly this: the projection estimator of a
  domain is unbiased only if the residuals are unrelated to the domains.
- **The bias-corrected projection estimator** removes that bias. Its
  error (7.6%) is still smaller than that of the direct estimator, and
  its intervals have close to nominal coverage (90%), but its RSE (9.2%)
  reflects the small Survey 2 sample of each kabupaten.
- **The optimal estimator** uses only the Survey 2 sample of each
  kabupaten, so for small domains it behaves like the direct estimator.
  It is designed for the total and large domains.

These figures come from one simulated sample, so they illustrate the
behaviour rather than measure it precisely.

## Practical advice

1.  Look for auxiliary variables that explain the differences
    **between** domains, such as domain-level covariates (`ntl` here).
    The better they explain the domain effects, the smaller the bias of
    the pure projection estimator.
2.  Report uncorrected projection estimates only when you are confident
    the working model captures the domain effects. Otherwise use
    `bias_correction = TRUE`, or compare both: large differences between
    them signal domain effects that the model misses.
3.  Check `diagnostics$rel_sum_w_resid`, especially with machine
    learning working models.
4.  For the population mean (or total), domain effects average out, and
    the projection and optimal estimators are both close to the truth:

``` r

svy1$all <- "all"
svy2$all <- "all"
p_all <- ma_projection(
  fm, cluster_ids = ~1, weight = "w", strata = "kab", domain = "all",
  working_model = linear_reg(), data_model = svy2, data_proj = svy1
)
o_all <- optimal_estimator(
  fm, cluster_ids = ~1, weight = "w", strata = "kab",
  data_model = svy2, data_proj = svy1
)
c(truth = mean(pop$exp), projection = p_all$projection$ypr, optimal = o_all$estimate$yopt)
#>      truth projection    optimal 
#>   586.1583   580.6141   580.7117
```

## Reference

Kim, J. K., & Rao, J. N. K. (2012). Combining data from two independent
surveys: a model-assisted approach. *Biometrika*, 99(1), 85–100.
<https://doi.org/10.1093/biomet/asr063>
