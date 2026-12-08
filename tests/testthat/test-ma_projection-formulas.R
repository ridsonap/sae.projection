library(testthat)

# Numerical checks of ma_projection() against the formulas of
# Kim & Rao (2012), Biometrika 99(1), 85-100.

data(df_svy22, package = "sae.projection")
data(df_svy23, package = "sae.projection")

d2 <- df_svy22[!is.na(df_svy22$income), ][1:3000, ]
d1 <- df_svy23[!is.na(df_svy23$income), ][1:3000, ]
d2$all <- 1
d1$all <- 1
fm <- income ~ age + sex + edu + disability

fit_w <- stats::lm(fm, data = d2, weights = WEIGHT)
yhat1 <- unname(stats::predict(fit_w, d1))
yhat2 <- unname(stats::fitted(fit_w))

design1 <- survey::svydesign(ids = ~PSU, weights = ~WEIGHT, data = transform(d1, yhat = yhat1))
design2 <- survey::svydesign(ids = ~PSU, weights = ~WEIGHT, data = transform(d2, e = income - yhat2))

run_proj <- function(...) {
  ma_projection(
    fm,
    cluster_ids = "PSU", weight = "WEIGHT",
    working_model = parsnip::linear_reg(),
    data_model = d2, data_proj = d1, ...
  )
}

test_that("linear working model is fitted with survey weights and satisfies condition (*)", {
  res <- run_proj(domain = "all", bias_correction = TRUE)

  expect_true(res$diagnostics$case_weights)
  expect_equal(res$prediction, yhat1, tolerance = 1e-8)
  # sum_{A2} w_i2 {y_i - m(x_i; beta_hat)} = 0
  expect_equal(res$diagnostics$rel_sum_w_resid, 0, tolerance = 1e-10)
})

test_that("logistic working model is fitted with survey weights and satisfies condition (*)", {
  n2 <- df_svy22[dplyr::between(df_svy22$age, 15, 24), ][1:3000, ]
  n1 <- df_svy23[dplyr::between(df_svy23$age, 15, 24), ][1:3000, ]

  res <- ma_projection(
    neet ~ sex + edu + disability,
    cluster_ids = "PSU", weight = "WEIGHT", domain = "REGENCY",
    working_model = parsnip::logistic_reg(),
    data_model = n2, data_proj = n1, var_replicates = 5
  )

  fit_glm <- stats::glm(neet ~ sex + edu + disability, family = stats::quasibinomial(), data = n2, weights = WEIGHT)
  expect_true(res$diagnostics$case_weights)
  expect_equal(res$prediction, unname(stats::predict(fit_glm, n1, type = "response")), tolerance = 1e-6)
  expect_equal(res$diagnostics$rel_sum_w_resid, 0, tolerance = 1e-8)
})

test_that("projection estimator of the total needs no bias correction (Theorem 1)", {
  res_p <- run_proj(domain = "all", summary_function = "total", bias_correction = FALSE, var_replicates = 5)
  res_bc <- run_proj(domain = "all", summary_function = "total", bias_correction = TRUE)

  # Y_p = sum_{A1} w_i1 y~_i
  expect_equal(res_p$projection$ypr, sum(d1$WEIGHT * yhat1), tolerance = 1e-10)
  # Y_p + sum_{A2} w_i2 (y_i - y~_i) = Y_p because the correction term is 0
  expect_equal(res_bc$projection$ypr, res_p$projection$ypr, tolerance = 1e-10)
})

test_that("bias-corrected domain estimator and its variance v1 + v2 match Kim & Rao", {
  res <- run_proj(domain = "REGENCY", bias_correction = TRUE)

  proj <- survey::svyby(~yhat, ~REGENCY, design1, survey::svymean)
  corr <- survey::svyby(~e, ~REGENCY, design2, survey::svymean)
  expected <- merge(proj, corr, by = "REGENCY")

  out <- merge(res$projection, expected, by = "REGENCY")
  expect_true(all(out$corrected))
  expect_equal(out$ypr, out$yhat + out$e, tolerance = 1e-8)
  expect_equal(out$var_proj, out$se.x^2, tolerance = 1e-8)
  expect_equal(out$var_model, out$se.y^2, tolerance = 1e-8)
  expect_equal(out$var_ypr, out$se.x^2 + out$se.y^2, tolerance = 1e-8)
})

test_that("replication variance of the pure projection estimator agrees with linearization", {
  res <- run_proj(domain = "REGENCY", bias_correction = FALSE, var_replicates = 300)
  out <- res$projection

  # Linearization: Y_dp = xbar_d1' beta_hat, so V_beta = xbar_d1' V(beta_hat) xbar_d1
  vcov_beta <- stats::vcov(survey::svyglm(fm, design = design2))
  X1 <- stats::model.matrix(fm[-2], d1)
  xbar <- rowsum(d1$WEIGHT * X1, d1$REGENCY) / as.vector(rowsum(d1$WEIGHT, d1$REGENCY))
  v_lin <- rowSums((xbar %*% vcov_beta) * xbar)
  v_lin <- v_lin[as.character(out$REGENCY)]

  expect_false(any(out$corrected))
  expect_equal(out$ypr, as.vector(xbar[as.character(out$REGENCY), ] %*% stats::coef(fit_w)), tolerance = 1e-8)
  expect_equal(out$var_proj, survey::svyby(~yhat, ~REGENCY, design1, survey::svymean)$se^2, tolerance = 1e-8)
  # Monte Carlo error of 300 bootstrap replicates is about 8%
  ratio <- out$var_model / v_lin
  expect_gt(stats::median(ratio), 0.8)
  expect_lt(stats::median(ratio), 1.25)
  expect_equal(out$var_ypr, out$var_proj + out$var_model)
})

test_that("domain absent from data_model includes the Survey 2 variance component", {
  d2_nodom <- d2
  d2_nodom$REGENCY <- NULL

  res <- ma_projection(
    fm,
    cluster_ids = "PSU", weight = "WEIGHT", domain = "REGENCY",
    working_model = parsnip::linear_reg(),
    data_model = d2_nodom, data_proj = d1, var_replicates = 20
  )

  expect_false(any(res$projection$corrected))
  expect_true(all(res$projection$var_model > 0))
  expect_true(all(res$projection$var_ypr > res$projection$var_proj))
})

test_that("domains unsampled in data_model fall back to the projection estimator", {
  d2_miss <- d2[d2$REGENCY != 1, ]
  args <- list(
    fm,
    cluster_ids = "PSU", weight = "WEIGHT", domain = "REGENCY",
    working_model = parsnip::linear_reg(),
    data_model = d2_miss, data_proj = d1, var_replicates = 20
  )

  res_p <- do.call(ma_projection, c(args, bias_correction = FALSE))
  expect_warning(
    res_bc <- do.call(ma_projection, c(args, bias_correction = TRUE)),
    "no sample in data_model"
  )

  missing_bc <- res_bc$projection[res_bc$projection$REGENCY == 1, ]
  missing_p <- res_p$projection[res_p$projection$REGENCY == 1, ]
  expect_false(missing_bc$corrected)
  expect_equal(missing_bc$ypr, missing_p$ypr)
  expect_equal(missing_bc$var_ypr, missing_p$var_ypr)
  expect_true(all(res_bc$projection$corrected[res_bc$projection$REGENCY != 1]))
})

test_that("Rao-Wu bootstrap draws n_h - 1 PSUs per stratum", {
  design <- survey::svydesign(ids = ~PSU, strata = ~STRATA, weights = ~WEIGHT, data = d2, nest = TRUE)
  boot <- sae.projection:::.rao_wu_bootstrap(design, replicates = 10, seed = 1)

  psu <- paste(d2$STRATA, d2$PSU)
  first <- !duplicated(psu)
  n_h <- c(table(d2$STRATA[first]))
  draws <- rowsum(boot$count[first, ], d2$STRATA[first])
  n_h_draws <- n_h[rownames(draws)]
  multi <- n_h_draws >= 2

  expect_true(all(draws[multi, ] == n_h_draws[multi] - 1))
  # Factors are constant within a PSU and rescaled by n_h / (n_h - 1)
  expect_true(all(apply(boot$factor, 2, function(f) all(tapply(f, psu, function(x) length(unique(x))) == 1))))
  n_h_row <- unname(n_h[as.character(d2$STRATA)])
  expect_equal(boot$factor[n_h_row >= 2, ], (boot$count * n_h_row / (n_h_row - 1))[n_h_row >= 2, ])
})


# Ratio working model: y_i = beta x_i + e_i with V(e_i) proportional to x_i.
# Kim & Rao (2012) estimate beta from sum_{A2} w_i2 (y_i - beta x_i) = 0,
# so beta_hat = sum w_i2 y_i / sum w_i2 x_i and condition (*) holds exactly.

run_ratio <- function(..., model_variance = ~age) {
  ma_projection(
    income ~ 0 + age,
    cluster_ids = "PSU", weight = "WEIGHT",
    working_model = parsnip::linear_reg(),
    data_model = d2, data_proj = d1,
    model_variance = model_variance, ...
  )
}

test_that("ratio working model gives beta_hat = sum w y / sum w x and satisfies condition (*)", {
  expect_no_warning(res <- run_ratio(domain = "all", summary_function = "total", var_replicates = 5))

  beta_hat <- sum(d2$WEIGHT * d2$income) / sum(d2$WEIGHT * d2$age)
  expect_equal(res$prediction, beta_hat * d1$age, tolerance = 1e-8)
  expect_equal(res$diagnostics$rel_sum_w_resid, 0, tolerance = 1e-10)
  # Projection estimator of the total is the classical ratio estimator X_1 * Y_2 / X_2
  expect_equal(res$projection$ypr, sum(d1$WEIGHT * d1$age) * beta_hat, tolerance = 1e-10)
})

test_that("replication variance of the ratio projection estimator agrees with linearization", {
  res <- run_ratio(domain = "REGENCY", var_replicates = 300)
  out <- res$projection

  # Y_dp = xbar_d1 * R_hat, so V_beta = xbar_d1^2 V(R_hat)
  v_ratio <- as.numeric(stats::vcov(survey::svyratio(~income, ~age, design2)))
  xbar <- tapply(d1$WEIGHT * d1$age, d1$REGENCY, sum) / tapply(d1$WEIGHT, d1$REGENCY, sum)
  v_lin <- xbar[as.character(out$REGENCY)]^2 * v_ratio

  ratio <- out$var_model / v_lin
  expect_gt(stats::median(ratio), 0.8)
  expect_lt(stats::median(ratio), 1.25)
})

test_that("model_variance is validated before fitting", {
  d2_bad <- d2
  d2_bad$age[1] <- 0
  expect_error(
    ma_projection(
      income ~ 0 + age, cluster_ids = "PSU", weight = "WEIGHT", domain = "all",
      working_model = parsnip::linear_reg(), data_model = d2_bad, data_proj = d1,
      model_variance = ~age
    ),
    "positive"
  )
  expect_error(run_ratio(domain = "all", model_variance = ~unknown_var), "not found")
  expect_error(run_ratio(domain = "all", model_variance = ~ age + sex), "single variable")
  expect_error(
    ma_projection(
      neet ~ sex + age, cluster_ids = "PSU", weight = "WEIGHT", domain = "all",
      working_model = parsnip::logistic_reg(), data_model = d2, data_proj = d1,
      model_variance = ~age
    ),
    "regression"
  )
})
