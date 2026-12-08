#' Optimal Estimator Using Full Information from Two Independent Surveys
#'
#' @description Computes the full-information optimal estimator of Kim & Rao (2012, Section 4) for the same two-survey setting as \code{\link{ma_projection}}:
#' \itemize{
#'    \item **Survey 1:** a large sample with the auxiliary variables \eqn{x} only (\code{data_proj}).
#'    \item **Survey 2:** a small sample with both \eqn{y} and \eqn{x} (\code{data_model}).
#' }
#' The totals of \eqn{x} estimated from both surveys are combined by generalized least squares, and the Survey 2 weights are calibrated to the combined total. Unlike the projection estimator, the optimal estimator is computed on Survey 2, so it is mainly useful for the population total or large domains, and as a benchmark for \code{\link{ma_projection}}.
#'
#' @references
#' \enumerate{
#'  \item Kim, J. K., & Rao, J. N. (2012). Combining data from two independent surveys: a model-assisted approach. Biometrika, 99(1), 85-100.
#'  \item Hidiroglou, M. (2001). Double sampling. Survey Methodology, 27, 143-154.
#' }
#'
#' @param formula A model formula \code{y ~ x1 + x2 + ...}. The response must exist in \code{data_model}; the auxiliary variables must exist in both \code{data_model} and \code{data_proj} and be measured in the same way.
#' @param cluster_ids Column name (character) or formula specifying cluster identifiers from highest to lowest level. Use \code{~0} or \code{~1} if there are no clusters.
#' @param weight Column name in \code{data_proj} and \code{data_model} representing the survey weights.
#' @param strata Column name for stratification; use \code{NULL} if no strata are used.
#' @param domain Character vector or formula specifying domain variable names in \code{data_model}, or \code{NULL} (default) for the whole population.
#' @param summary_function \code{"mean"} (default) or \code{"total"}.
#' @param data_model Data frame (small sample, Survey 2) containing both target and auxiliary variables.
#' @param data_proj Data frame (large sample, Survey 1) containing the auxiliary variables.
#' @param ... Additional arguments passed to \code{\link[survey]{svydesign}}.
#'
#' @details
#' Let \eqn{\hat X_1} and \eqn{\hat X_2} be the Horvitz-Thompson estimators of the total of the model matrix columns from Survey 1 and Survey 2, with design variances \eqn{V_1} and \eqn{V_2}. Since the surveys are independent, the generalized least squares combination is
#' \deqn{\tilde X_{opt} = \hat X_2 + K(\hat X_1 - \hat X_2), \quad K = V_2 (V_1 + V_2)^{-1},}
#' which for a scalar \eqn{x} equals \eqn{(V_{xx2}\hat X_1 + V_{xx1}\hat X_2)/(V_{xx1} + V_{xx2})} of Kim & Rao (2012). \eqn{K} uses the estimated variances, and a generalized inverse is used when \eqn{V_1 + V_2} is singular (for example, when both surveys reproduce the same population size exactly).
#'
#' The Survey 2 weights are calibrated to \eqn{\tilde X_{opt}} with the linear (GREG) distance, \eqn{w^*_{i2} = w_{i2}\{1 + x_i' T^{-1}(\tilde X_{opt} - \hat X_2)\}} with \eqn{T = \sum_{A_2} w_{i2} x_i x_i'}, and the estimator of a domain total is \eqn{\hat Y^*_d = \sum_{A_2} w^*_{i2}\delta_i(d) y_i}, as in Kim & Rao (2012). The domain estimates add up to the estimate of the total. Calibration uses the weighted regression coefficient \eqn{T^{-1}\sum_{A_2} w_{i2}x_i y_i} instead of the design-based coefficient \eqn{V_{yx2}V_{xx2}^{-1}} of the optimal estimator; the two coincide under simple random sampling. Domain means are \eqn{\hat Y^*_d / \sum_{A_2} w^*_{i2}\delta_i(d)}.
#'
#' \strong{Variance estimation.} Linearization gives \eqn{\hat Y^*_d \approx \hat X_1' g_d + \sum_{A_2} w_{i2} z_{id}} with \eqn{g_d = K' B_d}, \eqn{B_d = T^{-1}\sum_{A_2} w_{i2} x_i \delta_i(d) y_i} and \eqn{z_{id} = \delta_i(d) y_i - x_i' g_d}. The variance estimator is \eqn{g_d' V_1 g_d + v_2(z_{id})}, where the first term (\code{var_survey1}) comes from Survey 1 and the second (\code{var_survey2}) is the design variance of a Survey 2 total. For domain means, \eqn{y_i} is replaced by \eqn{y_i - \hat{\bar Y}_d} and the variance is divided by \eqn{(\sum_{A_2} w^*_{i2}\delta_i(d))^2}.
#'
#' Domains not sampled in Survey 2 have no estimate; use \code{\link{ma_projection}} for them.
#'
#' @return A list containing:
#'   \item{estimate}{A data frame with the domain variable(s), if any, and
#'     \itemize{
#'       \item \code{yopt} – Optimal estimate.
#'       \item \code{var_yopt} – Estimated variance, \code{var_survey1 + var_survey2}.
#'       \item \code{rse_yopt} – Relative standard error (in \%).
#'       \item \code{var_survey1} – Variance component due to \eqn{\hat X_1}.
#'       \item \code{var_survey2} – Variance component from Survey 2.
#'       \item \code{n_model} – Number of Survey 2 observations in the domain.
#'     }}
#'   \item{x_opt}{Named vector \eqn{\tilde X_{opt}} of combined totals of the model matrix columns.}
#'   \item{x_hat}{Data frame with \eqn{\hat X_1}, \eqn{\hat X_2} and \eqn{\tilde X_{opt}}.}
#'   \item{weights}{Calibrated weights \eqn{w^*_{i2}} for the rows of \code{data_model}.}
#'
#' @export
#'
#' @examples
#' \dontrun{
#' library(sae.projection)
#'
#' df_svy22_income <- df_svy22[!is.na(df_svy22$income), ]
#' df_svy23_income <- df_svy23[!is.na(df_svy23$income), ]
#'
#' opt <- optimal_estimator(
#'   income ~ age + sex + edu + disability,
#'   cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
#'   domain = "PROV",
#'   data_model = df_svy22_income,
#'   data_proj = df_svy23_income,
#'   nest = TRUE
#' )
#' opt$estimate
#' }
#' @md
optimal_estimator <- function(
    formula, cluster_ids, weight, strata = NULL, domain = NULL,
    summary_function = "mean", data_model, data_proj, ...) {

  # Variable validation ---------------------------------------------------
  cluster_ids <- .check_variable(cluster_ids, data_model, data_proj, model_required = TRUE)
  weight <- .check_variable(weight, data_model, data_proj, model_required = TRUE)
  strata <- .check_variable(strata, data_model, data_proj, model_required = TRUE)
  summary_function <- match.arg(summary_function, c("mean", "total"))

  y_name <- as.character(rlang::f_lhs(formula))
  if (length(y_name) != 1 || !y_name %in% colnames(data_model)) {
    cli::cli_abort('Target variable "{y_name}" is not found in data_model')
  }
  y <- data_model[[y_name]]
  if (!is.numeric(y) && !is.logical(y)) {
    cli::cli_abort("Target variable {.val {y_name}} must be numeric.")
  }
  if (anyNA(y)) {
    cli::cli_abort("Target variable {.val {y_name}} has missing values in data_model.")
  }
  y <- as.numeric(y)

  rhs <- stats::delete.response(stats::terms(formula))
  x_names <- all.vars(rhs)
  for (nm in x_names) {
    if (!nm %in% colnames(data_model)) cli::cli_abort('Auxiliary variable "{nm}" is not found in data_model')
    if (!nm %in% colnames(data_proj)) cli::cli_abort('Auxiliary variable "{nm}" is not found in data_proj')
  }

  domain_chr <- NULL
  if (!is.null(domain)) {
    domain_chr <- if (methods::is(domain, "formula")) all.vars(domain) else domain
    missing_dom <- setdiff(domain_chr, colnames(data_model))
    if (length(missing_dom) > 0) {
      cli::cli_abort('domain variable "{missing_dom[1]}" is not found in the data_model')
    }
    if (anyNA(data_model[domain_chr])) {
      cli::cli_abort("Domain variable(s) have missing values in data_model.")
    }
  }

  # Model matrix with common factor levels in both surveys ----------------
  x_all <- rbind(data_model[x_names], data_proj[x_names])
  mf <- stats::model.frame(rhs, x_all, na.action = stats::na.pass)
  mm <- stats::model.matrix(rhs, mf)
  if (anyNA(mm)) {
    cli::cli_abort("Auxiliary variables have missing values in data_model or data_proj.")
  }
  n2 <- nrow(data_model)
  x2 <- mm[seq_len(n2), , drop = FALSE]
  x1 <- mm[-seq_len(n2), , drop = FALSE]

  # Survey designs and totals of x ---------------------------------------
  svy1_design <- survey::svydesign(ids = cluster_ids, weights = weight, strata = strata, data = data_proj, ...)
  svy2_design <- survey::svydesign(ids = cluster_ids, weights = weight, strata = strata, data = data_model, ...)
  w2 <- as.numeric(stats::weights(svy2_design))

  est1 <- survey::svytotal(x1, svy1_design)
  est2 <- survey::svytotal(x2, svy2_design)
  x_hat1 <- stats::coef(est1)
  x_hat2 <- stats::coef(est2)
  v1 <- unclass(stats::vcov(est1))
  v2 <- unclass(stats::vcov(est2))

  # GLS combination of X_1 and X_2 (Kim & Rao 2012, Section 4)
  k_mat <- v2 %*% .pinv(v1 + v2)
  x_opt <- as.vector(x_hat2 + k_mat %*% (x_hat1 - x_hat2))
  names(x_opt) <- colnames(mm)

  # Calibration (GREG) weights w*_i2 with sum w*_i2 x_i = X_opt
  t_mat <- crossprod(x2, w2 * x2)
  if (qr(t_mat)$rank < ncol(t_mat)) {
    zero_cols <- colnames(x2)[colSums(abs(x2)) == 0]
    cli::cli_abort(c(
      "The model matrix of data_model is rank deficient, so the weights cannot be calibrated.",
      "i" = if (length(zero_cols) > 0) "Columns without data_model observations: {.val {zero_cols}}." else "Remove collinear auxiliary variables."
    ))
  }
  lambda <- solve(t_mat, x_opt - x_hat2)
  w_star <- w2 * as.vector(1 + x2 %*% lambda)

  # Domain estimates ------------------------------------------------------
  if (is.null(domain_chr)) {
    key <- factor(rep("all", n2))
    dom_df <- data.frame(row.names = 1)
  } else {
    key_chr <- .domain_key(data_model, domain_chr)
    first <- !duplicated(key_chr)
    dom_df <- data_model[first, domain_chr, drop = FALSE]
    ord <- do.call(order, unname(as.list(dom_df)))
    dom_df <- dom_df[ord, , drop = FALSE]
    key <- factor(key_chr, levels = key_chr[first][ord])
  }
  delta <- outer(as.integer(key), seq_len(nlevels(key)), "==") * 1
  colnames(delta) <- levels(key)

  n_star <- colSums(w_star * delta)
  y_tot <- colSums(w_star * delta * y)
  if (summary_function == "mean") {
    est <- y_tot / n_star
    y_mat <- delta * as.vector(y - delta %*% est)
    scale <- n_star^2
  } else {
    est <- y_tot
    y_mat <- delta * y
    scale <- rep(1, length(est))
  }

  # Linearization: Y*_d ~ X_1' g_d + sum_{A2} w_i2 (delta_i y_i - x_i' g_d)
  b_mat <- solve(t_mat, crossprod(x2, w2 * y_mat))
  g_mat <- crossprod(k_mat, b_mat)
  z_mat <- y_mat - x2 %*% g_mat
  var_survey1 <- colSums(g_mat * (v1 %*% g_mat)) / scale
  var_survey2 <- diag(as.matrix(stats::vcov(survey::svytotal(z_mat, svy2_design)))) / scale
  var_yopt <- var_survey1 + var_survey2

  estimate <- dom_df
  estimate$yopt <- unname(est)
  estimate$var_yopt <- unname(var_yopt)
  estimate$rse_yopt <- unname(ifelse(est != 0, sqrt(pmax(0, var_yopt)) * 100 / abs(est), NA_real_))
  estimate$var_survey1 <- unname(var_survey1)
  estimate$var_survey2 <- unname(var_survey2)
  estimate$n_model <- unname(colSums(delta))
  rownames(estimate) <- NULL

  list(
    estimate = estimate,
    x_opt = x_opt,
    x_hat = data.frame(term = colnames(mm), x_hat1 = unname(x_hat1), x_hat2 = unname(x_hat2), x_opt = unname(x_opt)),
    weights = w_star
  )
}


# Moore-Penrose generalized inverse via the singular value decomposition.
.pinv <- function(m, tol = sqrt(.Machine$double.eps)) {
  s <- svd(m)
  keep <- s$d > tol * max(s$d, 0)
  if (!any(keep)) {
    return(matrix(0, ncol(m), nrow(m)))
  }
  s$v[, keep, drop = FALSE] %*% (t(s$u[, keep, drop = FALSE]) / s$d[keep])
}
