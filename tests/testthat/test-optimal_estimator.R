library(testthat)

# Checks of optimal_estimator() against the full-information estimator of
# Kim & Rao (2012), Section 4:
#   Y_opt = Y_2 + B (X_opt - X_2),
#   X_opt = (V_xx2 X_1 + V_xx1 X_2) / (V_xx1 + V_xx2),  B = V_yx2 / V_xx2.

# Population A of the Kim & Rao (2012) simulation study.
set.seed(2012)
N <- 10000
pop <- data.frame(x = stats::rchisq(N, df = 2))
pop$y <- 1 + 0.7 * pop$x + stats::rnorm(N, sd = sqrt(2))
pop$dom <- ifelse(stats::runif(N) < 0.3, "a", "b")

draw_srs <- function(n) {
  s <- pop[sample.int(N, n), ]
  s$w <- N / n
  s
}

run_opt <- function(s1, s2, ...) {
  optimal_estimator(
    y ~ x,
    cluster_ids = ~1, weight = "w",
    data_model = s2, data_proj = s1, ...
  )
}

test_that("optimal estimator of the total matches Kim & Rao (2012) under SRS", {
  set.seed(1)
  s1 <- draw_srs(500)
  s2 <- draw_srs(100)
  res <- run_opt(s1, s2, summary_function = "total")

  des1 <- survey::svydesign(ids = ~1, weights = ~w, data = s1)
  des2 <- survey::svydesign(ids = ~1, weights = ~w, data = s2)
  e1 <- survey::svytotal(~x, des1)
  e2 <- survey::svytotal(~ y + x, des2)
  v1 <- as.numeric(stats::vcov(e1))
  v2 <- stats::vcov(e2)
  x_opt <- (v2["x", "x"] * coef(e1)[["x"]] + v1 * coef(e2)[["x"]]) / (v1 + v2["x", "x"])
  y_opt <- coef(e2)[["y"]] + v2["y", "x"] / v2["x", "x"] * (x_opt - coef(e2)[["x"]])

  expect_equal(res$estimate$yopt, y_opt, tolerance = 1e-8)
  expect_equal(unname(res$x_opt["x"]), x_opt, tolerance = 1e-8)
  # The weights w*_i2 are calibrated to X_opt (and to N through the intercept)
  expect_equal(sum(res$weights * s2$x), x_opt, tolerance = 1e-8)
  expect_equal(sum(res$weights), N, tolerance = 1e-8)
})

test_that("domain estimates use calibration weights and are internally consistent", {
  set.seed(2)
  s1 <- draw_srs(500)
  s2 <- draw_srs(100)
  tot <- run_opt(s1, s2, summary_function = "total")
  dom_tot <- run_opt(s1, s2, domain = "dom", summary_function = "total")
  dom_mean <- run_opt(s1, s2, domain = "dom", summary_function = "mean")

  # sum_d Y*_d = Y_opt
  expect_equal(sum(dom_tot$estimate$yopt), tot$estimate$yopt, tolerance = 1e-8)

  # Same point estimates as survey::calibrate() to X_opt
  des2 <- survey::svydesign(ids = ~1, weights = ~w, data = s2)
  cal <- survey::calibrate(des2, ~x, population = c(`(Intercept)` = unname(tot$x_opt[1]), x = unname(tot$x_opt[2])))
  ref_tot <- survey::svyby(~y, ~dom, cal, survey::svytotal)
  ref_mean <- survey::svyby(~y, ~dom, cal, survey::svymean)
  expect_equal(dom_tot$estimate$yopt, unname(ref_tot$y), tolerance = 1e-8)
  expect_equal(dom_mean$estimate$yopt, unname(ref_mean$y), tolerance = 1e-8)

  expect_equal(dom_tot$estimate$var_yopt, dom_tot$estimate$var_survey1 + dom_tot$estimate$var_survey2)
})

test_that("variance estimator of the optimal estimator is approximately unbiased", {
  skip_on_cran()
  set.seed(3)
  sims <- t(replicate(400, {
    res <- run_opt(draw_srs(500), draw_srs(100), domain = "dom", summary_function = "total")
    c(res$estimate$yopt, res$estimate$var_yopt)
  }))
  true_tot <- tapply(pop$y, pop$dom, sum)

  # Columns: estimate a, estimate b, variance a, variance b
  expect_lt(max(abs(colMeans(sims[, 1:2]) / true_tot - 1)), 0.01)
  rel_var <- colMeans(sims[, 3:4]) / apply(sims[, 1:2], 2, stats::var)
  expect_true(all(rel_var > 0.8 & rel_var < 1.25))
})

test_that("optimal estimator works with stratified cluster designs", {
  data(df_svy22, package = "sae.projection")
  data(df_svy23, package = "sae.projection")
  d2 <- df_svy22[!is.na(df_svy22$income), ][1:3000, ]
  d1 <- df_svy23[!is.na(df_svy23$income), ][1:3000, ]

  dom <- optimal_estimator(
    income ~ age + sex + edu,
    cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA", domain = "REGENCY",
    summary_function = "total", data_model = d2, data_proj = d1, nest = TRUE
  )
  tot <- optimal_estimator(
    income ~ age + sex + edu,
    cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
    summary_function = "total", data_model = d2, data_proj = d1, nest = TRUE
  )

  # Domains are sorted like survey::svyby()
  expect_equal(dom$estimate$REGENCY, sort(unique(d2$REGENCY)))
  expect_true(all(is.finite(dom$estimate$var_yopt) & dom$estimate$var_yopt > 0))
  expect_equal(sum(dom$estimate$yopt), tot$estimate$yopt, tolerance = 1e-8)
  expect_equal(sum(dom$weights * stats::model.matrix(~ age + sex + edu, d2)[, "age"]), unname(dom$x_opt["age"]), tolerance = 1e-6)
})

test_that("optimal_estimator validates its inputs", {
  s1 <- draw_srs(50)
  s2 <- draw_srs(20)
  expect_error(optimal_estimator(z ~ x, cluster_ids = ~1, weight = "w", data_model = s2, data_proj = s1), "not found")
  s1_nox <- s1
  s1_nox$x <- NULL
  expect_error(optimal_estimator(y ~ x, cluster_ids = ~1, weight = "w", data_model = s2, data_proj = s1_nox), "not found")
  s2_na <- s2
  s2_na$y[1] <- NA
  expect_error(optimal_estimator(y ~ x, cluster_ids = ~1, weight = "w", data_model = s2_na, data_proj = s1), "missing")
  expect_error(optimal_estimator(y ~ x, cluster_ids = ~1, weight = "w", domain = "nope", data_model = s2, data_proj = s1), "not found")
})
