#' Model-Assisted Projection Estimator
#'
#' @description The function addresses the problem of combining information from two or more independent surveys, a common challenge in survey sampling. It focuses on cases where: \cr
#' \itemize{
#'    \item **Survey 1:** A large sample collects only auxiliary information.
#'    \item **Survey 2:** A much smaller sample collects both the variables of interest and the auxiliary variables.
#' }
#' The function implements a model-assisted projection estimation method based on a working model. The working models that can be used include several machine learning models that can be seen in the details section.
#'
#' @references
#' \enumerate{
#'  \item Kim, J. K., & Rao, J. N. (2012). Combining data from two independent surveys: a model-assisted approach. Biometrika, 99(1), 85-100.
#' }
#'
#' @param formula A model formula. All variables used must exist in both \code{data_model} and \code{data_proj}.
#' @param cluster_ids Column name (character) or formula specifying cluster identifiers from highest to lowest level. Use \code{~0} or \code{~1} if there are no clusters.
#' @param weight Column name in \code{data_proj} (and \code{data_model}) representing the survey weights.
#' @param strata Column name for stratification; use \code{NULL} if no strata are used.
#' @param domain Character vector or formula specifying domain variable names. Must be present in \code{data_proj}.
#' @param summary_function A function to compute domain-level estimates (default: \code{"mean"}, \code{"total"}, \code{"variance"}).
#' @param working_model A parsnip model object specifying the working model (see \verb{@details}).
#' @param data_model Data frame (small sample, Survey 2) containing both target and auxiliary variables.
#' @param data_proj Data frame (large sample, Survey 1) containing auxiliary variables and domain variables.
#' @param model_metric A \code{yardstick::metric_set()} function, or \code{NULL} to use default metrics.
#' @param cv_folds Number of folds for k-fold cross-validation.
#' @param tuning_grid Either a data frame with tuning parameters or a positive integer specifying the number of grid search candidates.
#' @param parallel_over Specifies parallelization mode: \code{"resamples"}, \code{"everything"}, or \code{NULL}.
#' @param cores Integer specifying number of cores for parallel execution. If \code{NULL}, defaults to at most 2 cores.
#' @param seed Integer seed for reproducibility.
#' @param bias_correction Logical; if \code{TRUE}, adds the domain-level bias correction \eqn{\sum_{A_2} w_{i2}\delta_i(d)(y_i - \tilde{y}_i)} from Survey 2 for domains sampled in \code{data_model}. If \code{FALSE} (default), uses the pure projection estimator \eqn{\hat{Y}_{d,p} = \sum_{A_1} w_{i1}\delta_i(d)\tilde{y}_i} of Kim & Rao (2012).
#' @param var_replicates Number of bootstrap replicates of Survey 2 used to estimate the variance of uncorrected projection estimates due to estimating the working model (see \verb{@details}). Each replicate refits the working model, so computing time grows linearly with this number.
#' @param return_yhat Logical; if \code{TRUE}, returns survey estimates of the target variable from \code{data_model}.
#' @param model_variance One-sided formula with a single positive variable \eqn{c_i}, giving the working model variance \eqn{V(e_i) \propto c_i}, or \code{NULL} (default) for constant variance. The working model is then fitted with weights \eqn{w_{i2}/c_i}. Use \code{income ~ 0 + x} with \code{model_variance = ~x} for the ratio model of Kim & Rao (2012); see \verb{@details}. Only for regression working models whose engine supports case weights.
#' @param ... Additional arguments passed to \code{\link[survey]{svydesign}}.
#'
#' @return A list containing:
#'   \item{working_model}{The extracted fit engine from the final workflow.}
#'   \item{model}{Alias for \code{working_model}.}
#'   \item{prediction}{A vector of predicted values or probabilities on \code{data_proj}.}
#'   \item{projection}{A data frame with domain-level estimates.}
#'     \itemize{
#'       \item \code{domain} – Domain identifier(s).
#'       \item \code{ypr} – Projection estimator results for each domain.
#'       \item \code{var_ypr} – Estimated variance of the projection estimator, \code{var_proj + var_model}.
#'       \item \code{rse_ypr} – Relative standard error (in \%).
#'       \item \code{var_proj} – Variance component from Survey 1, treating the synthetic values as fixed.
#'       \item \code{var_model} – Variance component from Survey 2: the linearization variance of the bias correction term for corrected domains, or the replication variance due to the working model for uncorrected domains.
#'       \item \code{corrected} – Whether the bias correction was applied to the domain.
#'     }
#'   \item{df_result}{Alias for \code{projection}.}
#'   \item{diagnostics}{A list with \code{case_weights} (whether the working model was fitted with survey weights), \code{sum_w_resid} (\eqn{\sum_{A_2} w_{i2}(y_i - \tilde{y}_i)}) and \code{rel_sum_w_resid} (the same divided by \eqn{\sum_{A_2} w_{i2} y_i}). Kim & Rao (2012) require \code{sum_w_resid = 0} for the projection estimator to be design-consistent.}
#'   \item{return_yhat}{(Optional) Survey estimates of the target variable from \code{data_model}, present when \code{return_yhat = TRUE}.}
#'
#' @export
#' @import bonsai
#' @import tidymodels
#' @import lightgbm
#' @import ranger
#'
#' @details
#' The following working models are supported via the \pkg{parsnip} interface:
#' \itemize{
#'   \item \code{linear_reg()} – Linear regression
#'   \item \code{logistic_reg()} – Logistic regression
#'   \item \code{linear_reg(engine = "stan")} – Bayesian linear regression
#'   \item \code{logistic_reg(engine = "stan")} – Bayesian logistic regression
#'   \item \code{poisson_reg()} – Poisson regression
#'   \item \code{decision_tree()} – Decision tree
#'   \item \code{nearest_neighbor()} – k-Nearest Neighbors (k-NN)
#'   \item \code{naive_bayes()} – Naive Bayes classifier
#'   \item \code{mlp()} – Multi-layer perceptron (neural network)
#'   \item \code{svm_linear()} – Support vector machine with linear kernel
#'   \item \code{svm_poly()} – Support vector machine with polynomial kernel
#'   \item \code{svm_rbf()} – Support vector machine with radial basis function (RBF) kernel
#'   \item \code{bag_tree()} – Bagged decision tree
#'   \item \code{bart()} – Bayesian Additive Regression Trees (BART)
#'   \item \code{rand_forest(engine = "ranger")} – Random forest (via ranger)
#'   \item \code{rand_forest(engine = "aorsf")} – Accelerated oblique random forest (AORF; Jaeger et al. 2022, 2024)
#'   \item \code{boost_tree(engine = "lightgbm")} – Gradient boosting (LightGBM)
#'   \item \code{boost_tree(engine = "xgboost")} – Gradient boosting (XGBoost)
#' }
#' For a complete list of supported models and engines, see \href{https://www.tmwr.org/pre-proc-table}{Tidy Modeling With R}.
#'
#' \strong{Survey weights.} The working model is fitted with the Survey 2 weights as case weights. For linear and logistic regression with an intercept this solves \eqn{\sum_{A_2} w_{i2} x_i \{y_i - m(x_i; \beta)\} = 0}, which implies condition \eqn{\sum_{A_2} w_{i2}\{y_i - m(x_i; \hat\beta)\} = 0} of Kim & Rao (2012) under which the projection estimator is design-consistent for the total. Engines without case weight support are fitted unweighted with a warning. Machine learning models generally do not satisfy the condition; check \code{diagnostics} and consider \code{bias_correction = TRUE}.
#'
#' \strong{Ratio model.} Kim & Rao (2012) list the linear, logistic and ratio working models as models satisfying condition (*). The ratio model \eqn{y_i = \beta x_i + e_i} with \eqn{V(e_i) \propto x_i} is fitted with \code{linear_reg()}, the formula \code{y ~ 0 + x} and \code{model_variance = ~x}. Weighted least squares with weights \eqn{w_{i2}/x_i} gives \eqn{\hat\beta = \sum_{A_2} w_{i2} y_i / \sum_{A_2} w_{i2} x_i}, which solves \eqn{\sum_{A_2} w_{i2}(y_i - \beta x_i) = 0}, so condition (*) holds without an intercept and the projection estimator of the total is the classical ratio estimator \eqn{\hat X_1 \hat Y_2 / \hat X_2}. In general, condition (*) holds when \eqn{c_i} is a linear combination of the predictors.
#'
#' \strong{Variance estimation.} Following Kim & Rao (2012), the variance has a Survey 1 component and an independent Survey 2 component. For bias-corrected domains the Survey 2 component is the linearization variance of \eqn{\sum_{A_2} w_{i2}\delta_i(d)\hat{e}_i}. For uncorrected domains (\code{bias_correction = FALSE}, domains not sampled in Survey 2, or domains absent from \code{data_model}) it is the replication variance of Section 3 of Kim & Rao (2012): the working model is refitted on \code{var_replicates} Rao-Wu bootstrap replicates of Survey 2 (\eqn{n_h - 1} PSUs drawn with replacement per stratum) and the resulting projection estimates are compared with the full-sample estimate. The variance of an uncorrected domain estimate does not include its design bias when the working model does not hold in the domain.
#'
#' @examples
#' \dontrun{
#' library(sae.projection)
#' library(dplyr)
#' library(bonsai)
#'
#' df_svy22_income <- df_svy22 %>% filter(!is.na(income))
#' df_svy23_income <- df_svy23 %>% filter(!is.na(income))
#'
#' # Linear regression
#' lm_proj <- ma_projection(
#'   income ~ age + sex + edu + disability,
#'   cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
#'   domain = c("PROV", "REGENCY"),
#'   working_model = linear_reg(),
#'   data_model = df_svy22_income,
#'   data_proj = df_svy23_income,
#'   nest = TRUE
#' )
#'
#' df_svy22_neet <- df_svy22 %>%
#'      filter(between(age, 15, 24))
#' df_svy23_neet <- df_svy23 %>%
#'      filter(between(age, 15, 24))
#'
#' # Ratio model: income ~ beta * age with V(e) proportional to age
#' ratio_proj <- ma_projection(
#'   income ~ 0 + age,
#'   cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
#'   domain = c("PROV", "REGENCY"),
#'   working_model = linear_reg(),
#'   data_model = df_svy22_income,
#'   data_proj = df_svy23_income,
#'   model_variance = ~age,
#'   nest = TRUE
#' )
#'
#' # Logistic regression
#' lr_proj <- ma_projection(
#'   formula = neet ~ sex + edu + disability,
#'   cluster_ids = "PSU",
#'   weight = "WEIGHT",
#'   strata = "STRATA",
#'   domain = c("PROV", "REGENCY"),
#'   working_model = logistic_reg(),
#'   data_model = df_svy22_neet,
#'   data_proj = df_svy23_neet,
#'   nest = TRUE
#' )
#' }
#' @md
ma_projection <- function(
    formula, cluster_ids, weight, strata = NULL, domain,
    summary_function = "mean", working_model,
    data_model, data_proj, model_metric = NULL,
    cv_folds = 3, tuning_grid = 10, parallel_over = "resamples",
    cores = NULL, seed = 1, bias_correction = FALSE,
    var_replicates = 100, return_yhat = FALSE, model_variance = NULL, ...) {

  # Variable validation ---------------------------------------------------
  cluster_ids <- .check_variable(cluster_ids, data_model, data_proj, model_required = TRUE)
  weight <- .check_variable(weight, data_model, data_proj, model_required = TRUE)
  strata <- .check_variable(strata, data_model, data_proj, model_required = TRUE)

  if (!is.numeric(var_replicates) || length(var_replicates) != 1 || var_replicates < 2) {
    cli::cli_abort("{.arg var_replicates} must be a single number >= 2.")
  }
  var_replicates <- as.integer(var_replicates)

  # Check domain variable(s)
  domain_chr <- domain
  if (methods::is(domain, "formula")) {
    domain_chr <- all.vars(domain)
  }
  has_domain_in_proj <- all(domain_chr %in% colnames(data_proj))
  if (!has_domain_in_proj) {
    diff_proj <- setdiff(domain_chr, colnames(data_proj))
    cli::cli_abort('domain variable "{diff_proj[1]}" is not found in the data_proj')
  }

  has_domain_in_model <- all(domain_chr %in% colnames(data_model))
  if (methods::is(domain, "character")) {
    domain <- stats::as.formula(paste0("~", paste(domain, collapse = " + ")))
  }

  # Target variable and problem mode --------------------------------------
  y_name <- as.character(rlang::f_lhs(formula))
  if (!y_name %in% colnames(data_model)) {
    cli::cli_abort('Target variable "{y_name}" is not found in data_model')
  }
  y <- data_model[[y_name]]

  # Determine problem type (regression or classification)
  model_mode <- working_model$mode
  if (!is.null(model_mode) && model_mode != "unknown") {
    type <- model_mode
  } else if (inherits(y, c("factor", "character", "logical"))) {
    type <- "classification"
  } else {
    type <- "regression"
  }

  if (type == "regression") {
    if (is.null(model_metric)) model_metric <- yardstick::metric_set(yardstick::rmse)
  } else {
    if (is.null(model_metric)) model_metric <- yardstick::metric_set(yardstick::f_meas)
    if (!is.factor(data_model[[y_name]])) {
      data_model[[y_name]] <- as.factor(data_model[[y_name]])
      y <- data_model[[y_name]]
    }
  }

  summary_function <- match.arg(summary_function, c("mean", "total", "variance"))
  if (summary_function == "mean") {
    FUN <- survey::svymean
  } else if (summary_function == "total") {
    FUN <- survey::svytotal
  } else if (summary_function == "variance") {
    FUN <- survey::svyvar
  } else {
    cli::cli_abort('summary_function must be "mean", "total", or "variance" not {summary_function}')
  }

  # Survey 2 design (needed for model weights and variance) ---------------
  svy2_design <- survey::svydesign(
    ids = cluster_ids,
    weights = weight,
    strata = strata,
    data = data_model,
    ...
  )
  w2 <- as.numeric(stats::weights(svy2_design))

  # Kim & Rao (2012) condition: sum_{A2} w_i2 {y_i - m(x_i; beta_hat)} = 0.
  # It holds for GLMs with canonical link when beta_hat solves the
  # survey-weighted estimating equation and the model has an intercept.
  model_spec <- parsnip::set_mode(working_model, mode = type)
  use_case_weights <- parsnip::case_weights_allowed(model_spec)

  # Working model variance V(e_i) proportional to c_i: fit with weights w_i2 / c_i.
  c_var <- 1
  if (!is.null(model_variance)) {
    c_var <- .model_variance(model_variance, data_model)
    if (type != "regression") {
      cli::cli_abort("{.arg model_variance} is only supported for regression working models.")
    }
    if (!use_case_weights) {
      cli::cli_abort("{.arg model_variance} requires an engine that supports case weights, not {.val {model_spec$engine}}.")
    }
  }

  if (!use_case_weights) {
    cli::cli_warn(c(
      "The engine {.val {model_spec$engine}} does not support case weights; the working model is fitted without survey weights.",
      "i" = "Condition (*) of Kim & Rao (2012) is not guaranteed, so the projection estimator may be design-biased."
    ))
  }
  no_intercept <- attr(stats::terms(formula, data = data_model), "intercept") == 0

  # Model specification and tuning ----------------------------------------
  all_tune <- grepl("tune", as.character(sapply(working_model[["args"]], rlang::quo_get_expr)))
  no_tune <- all(all_tune == FALSE)
  has_re <- has_random_effect(formula)

  if (has_re || no_tune) {
    # Fits the working model with weights `w` (or, for engines without case
    # weight support, with rows replicated `m` times).
    fit_working_model <- function(w, m = NULL) {
      if (use_case_weights) {
        parsnip::fit(model_spec, formula, data_model, case_weights = hardhat::importance_weights(w))
      } else if (is.null(m)) {
        parsnip::fit(model_spec, formula, data_model)
      } else {
        parsnip::fit(model_spec, formula, data_model[rep(seq_len(nrow(data_model)), times = m), , drop = FALSE])
      }
    }
  } else {
    if (use_case_weights) {
      data_model$.case_weights <- hardhat::importance_weights(w2 / c_var)
      rec_formula <- stats::update(formula, . ~ . + .case_weights)
    } else {
      rec_formula <- formula
    }
    model_rec <- recipes::recipe(rec_formula, data = data_model) %>%
      recipes::step_dummy(recipes::all_nominal_predictors()) %>%
      recipes::step_zv(recipes::all_predictors())

    model_wf <- workflows::workflow() %>%
      workflows::add_model(model_spec) %>%
      workflows::add_recipe(model_rec)
    if (use_case_weights) {
      model_wf <- workflows::add_case_weights(model_wf, .case_weights)
    }

    # Set k-fold cross-validation
    set.seed(seed)
    if (type == "regression") {
      model_fold <- rsample::vfold_cv(data_model, v = cv_folds)
    } else {
      model_fold <- rsample::vfold_cv(data_model, v = cv_folds, strata = y_name)
    }

    if (is.null(cores)) {
      max_cores <- parallel::detectCores(logical = FALSE)
      if (is.na(max_cores) || max_cores < 1) max_cores <- 1
      cores <- min(2, max_cores)
    }

    cl <- parallel::makePSOCKcluster(cores)
    on.exit(parallel::stopCluster(cl), add = TRUE)
    doParallel::registerDoParallel(cl)

    set.seed(seed)
    tune_results <- model_wf %>%
      tune::tune_grid(
        resamples = model_fold,
        grid = tuning_grid,
        metrics = model_metric,
        control = tune::control_grid(parallel_over = parallel_over, verbose = FALSE, save_pred = TRUE, save_workflow = TRUE)
      )

    best_param <- tune::select_best(tune_results, metric = names(attr(model_metric, "metrics"))[1])
    final_wf <- tune::finalize_workflow(model_wf, best_param)

    fit_working_model <- function(w, m = NULL) {
      if (use_case_weights) {
        data_model$.case_weights <- hardhat::importance_weights(w)
        parsnip::fit(final_wf, data_model)
      } else if (is.null(m)) {
        parsnip::fit(final_wf, data_model)
      } else {
        parsnip::fit(final_wf, data_model[rep(seq_len(nrow(data_model)), times = m), , drop = FALSE])
      }
    }
  }

  # Survey weights are not frequencies, so glm's binomial warning about
  # non-integer successes is expected (survey::svyglm uses quasibinomial).
  fit_unmuffled <- fit_working_model
  fit_working_model <- function(w, m = NULL) {
    withCallingHandlers(fit_unmuffled(w / c_var, m), warning = function(cnd) {
      if (grepl("non-integer #successes", conditionMessage(cnd), fixed = TRUE)) {
        invokeRestart("muffleWarning")
      }
    })
  }

  final_fit <- fit_working_model(w2)
  final_model <- tune::extract_fit_engine(final_fit)

  # Prediction on Survey 1 and Survey 2 -----------------------------------
  if (type == "classification") {
    levs <- levels(data_model[[y_name]])
    pos_level <- if ("1" %in% levs) "1" else if ("Yes" %in% levs) "Yes" else levs[length(levs)]
    pos_col <- paste0(".pred_", pos_level)

    predict_y <- function(fit, new_data) {
      prob <- stats::predict(fit, new_data = new_data, type = "prob")
      if (!pos_col %in% colnames(prob)) pos_col <- colnames(prob)[ncol(prob)]
      prob[[pos_col]]
    }
    y_num <- as.numeric(as.character(data_model[[y_name]]) == pos_level)
  } else {
    predict_y <- function(fit, new_data) stats::predict(fit, new_data = new_data)[[1]]
    y_num <- y
  }

  data_proj$ypr <- predict_y(final_fit, data_proj)
  prediction <- predict_y(final_fit, data_model)
  data_model$bias <- y_num - prediction
  svy2_design <- stats::update(svy2_design, bias = data_model$bias)

  diagnostics <- list(
    case_weights = use_case_weights,
    sum_w_resid = sum(w2 * data_model$bias, na.rm = TRUE),
    rel_sum_w_resid = sum(w2 * data_model$bias, na.rm = TRUE) / sum(w2 * y_num, na.rm = TRUE)
  )
  # Without an intercept, condition (*) holds only for special models such as
  # the ratio model, so check it numerically.
  if (no_intercept && abs(diagnostics$rel_sum_w_resid) > 1e-6) {
    cli::cli_warn("The working model has no intercept and does not satisfy condition (*) of Kim & Rao (2012) (relative weighted residual sum {signif(diagnostics$rel_sum_w_resid, 3)}).")
  }

  # Survey 1 estimation (Kim & Rao 2012 Projection Estimator) -------------
  svy1_design <- survey::svydesign(
    ids = cluster_ids,
    weights = weight,
    strata = strata,
    data = data_proj,
    ...
  )

  est_ypr <- survey::svyby(
    formula = ~ypr,
    by = domain,
    design = svy1_design,
    FUN = FUN,
    vartype = c("var")
  )
  colnames(est_ypr)[colnames(est_ypr) == "var"] <- "var_proj"
  df_result <- est_ypr

  # Bias correction (Survey 2 residuals) ----------------------------------
  # Corrected domains: Y_dp + sum_{A2} w_i2 d_i e_i, variance v1 + v2(d_i e_i).
  # Uncorrected domains: Y_dp, variance v1 + replication variance of Y_dp
  # due to beta_hat (Kim & Rao 2012, Section 3).
  corrected <- rep(FALSE, nrow(df_result))
  if (has_domain_in_model) {
    est_bias <- survey::svyby(
      formula = ~bias,
      by = domain,
      design = svy2_design,
      FUN = FUN,
      vartype = c("var")
    )
    colnames(est_bias)[colnames(est_bias) == "var"] <- "var_bias"
    df_result <- dplyr::left_join(df_result, est_bias, by = domain_chr)

    if (bias_correction) {
      corrected <- !is.na(df_result$bias)
      if (any(!corrected)) {
        cli::cli_warn("{sum(!corrected)} domain(s) have no sample in data_model; their estimates are not bias-corrected (see column {.field corrected}).")
      }
    }
  } else if (bias_correction) {
    cli::cli_warn("Domain variable(s) not found in data_model. bias_correction = TRUE ignored; using pure projection estimator.")
  }

  var_model <- rep(NA_real_, nrow(df_result))
  if (any(corrected)) {
    var_model[corrected] <- df_result$var_bias[corrected]
  }
  if (any(!corrected)) {
    v_rep <- .replication_variance(
      fit_working_model = fit_working_model,
      predict_y = predict_y,
      design = svy2_design,
      w = w2,
      data_proj = data_proj,
      w_proj = as.numeric(stats::weights(svy1_design)),
      domain_chr = domain_chr,
      summary_function = summary_function,
      replicates = var_replicates,
      seed = seed
    )
    var_model[!corrected] <- unname(v_rep[.domain_key(df_result, domain_chr)[!corrected]])
  }

  ypr_final <- df_result$ypr
  ypr_final[corrected] <- ypr_final[corrected] + df_result$bias[corrected]
  var_ypr_final <- df_result$var_proj + var_model
  df_result[, intersect(c("bias", "var_bias"), colnames(df_result))] <- NULL

  rse_ypr <- ifelse(ypr_final != 0, sqrt(pmax(0, var_ypr_final)) * 100 / ypr_final, 0)

  df_result$ypr <- ypr_final
  df_result$var_ypr <- var_ypr_final
  df_result$rse_ypr <- rse_ypr
  df_result$var_model <- var_model
  df_result$corrected <- corrected
  df_result <- df_result[, c(domain_chr, "ypr", "var_ypr", "rse_ypr", "var_proj", "var_model", "corrected")]

  all_result <- list(
    working_model = final_model,
    model = final_model,
    prediction = data_proj$ypr,
    projection = df_result,
    df_result = df_result,
    diagnostics = diagnostics
  )

  # Return direct estimates of y on Survey 2 if requested ----------------
  if (return_yhat) {
    if (has_domain_in_model) {
      est_y <- survey::svyby(
        formula = stats::as.formula(paste0("~", y_name)),
        by = domain,
        design = svy2_design,
        FUN = FUN,
        vartype = c("var", "cvpct")
      )
      colnames(est_y)[colnames(est_y) == "cv%"] <- "rse"
      all_result$return_yhat <- est_y
    } else {
      cli::cli_warn("return_yhat = TRUE ignored because domain is not present in data_model.")
    }
  }

  return(all_result)
}


# Replication variance of the projection domain estimator due to estimating
# the working model on Survey 2 (Kim & Rao 2012, Section 3). Replicate weights
# for Survey 2 come from the Rao-Wu rescaling bootstrap with m_h = n_h - 1
# PSUs drawn with replacement within each stratum; the working model is refitted
# on every replicate and projected onto Survey 1 with its full-sample weights.
.replication_variance <- function(fit_working_model, predict_y, design, w,
                                  data_proj, w_proj, domain_chr,
                                  summary_function, replicates, seed) {
  key_proj <- factor(.domain_key(data_proj, domain_chr))
  theta <- .domain_point(data_proj$ypr, w_proj, key_proj, summary_function)

  boot <- .rao_wu_bootstrap(design, replicates, seed)
  sq_dev <- vapply(seq_len(replicates), function(k) {
    fit_k <- fit_working_model(w * boot$factor[, k], boot$count[, k])
    theta_k <- .domain_point(predict_y(fit_k, data_proj), w_proj, key_proj, summary_function)
    (theta_k - theta)^2
  }, numeric(length(theta)))

  v <- rowMeans(matrix(sq_dev, nrow = length(theta)))
  names(v) <- names(theta)
  v
}


.rao_wu_bootstrap <- function(design, replicates, seed) {
  strata <- as.character(design$strata[, 1])
  psu <- paste(strata, design$cluster[, 1], sep = "\r")
  psu_id <- match(psu, unique(psu))
  psu_strata <- factor(strata[!duplicated(psu)])

  n_h <- tabulate(psu_strata)
  psu_n_h <- n_h[as.integer(psu_strata)]
  if (any(n_h < 2)) {
    cli::cli_warn("{sum(n_h < 2)} stratum/strata in data_model have a single PSU; they do not contribute to the replication variance.")
  }

  # Each stratum h draws n_h - 1 of its PSUs with replacement.
  psu_order <- order(as.integer(psu_strata))
  first <- cumsum(c(1, n_h[-length(n_h)]))
  draw_strata <- rep(seq_along(n_h), times = pmax(n_h - 1, 0))

  set.seed(seed)
  count_psu <- vapply(seq_len(replicates), function(k) {
    pos <- first[draw_strata] + floor(stats::runif(length(draw_strata)) * n_h[draw_strata])
    tabulate(psu_order[pos], nbins = length(psu_strata))
  }, numeric(length(psu_strata)))
  count_psu <- matrix(count_psu, nrow = length(psu_strata))
  count_psu[psu_n_h < 2, ] <- 1

  factor_psu <- count_psu * ifelse(psu_n_h < 2, 1, psu_n_h / (psu_n_h - 1))
  list(
    count = count_psu[psu_id, , drop = FALSE],
    factor = factor_psu[psu_id, , drop = FALSE]
  )
}


.domain_key <- function(data, domain_chr) {
  do.call(paste, c(lapply(as.data.frame(data)[domain_chr], as.character), sep = "\r"))
}


.domain_point <- function(y, w, key, summary_function) {
  sw <- tapply(w, key, sum)
  swy <- tapply(w * y, key, sum)
  switch(summary_function,
    total = swy,
    mean = swy / sw,
    variance = {
      mu <- (swy / sw)[as.integer(key)]
      n <- tapply(y, key, length)
      tapply(w * (y - mu)^2, key, sum) / sw * n / (n - 1)
    }
  )
}


# Variance function c_i of the working model, V(e_i) proportional to c_i.
.model_variance <- function(model_variance, data_model) {
  if (!methods::is(model_variance, "formula") || length(model_variance) != 2 ||
      length(all.vars(model_variance)) != 1) {
    cli::cli_abort("{.arg model_variance} must be a one-sided formula with a single variable, such as {.code ~x}.")
  }
  var_name <- all.vars(model_variance)
  if (!var_name %in% colnames(data_model)) {
    cli::cli_abort('{.arg model_variance} variable "{var_name}" is not found in the data_model')
  }
  c_var <- data_model[[var_name]]
  if (!is.numeric(c_var) || anyNA(c_var) || any(c_var <= 0)) {
    cli::cli_abort("{.arg model_variance} variable {.val {var_name}} must be numeric, non-missing and strictly positive.")
  }
  as.numeric(c_var)
}


.check_variable <- function(variable, data_model, data_proj, model_required = TRUE) {
  if (is.null(variable)) {
    return(variable)
  }

  if (methods::is(variable, "formula")) {
    f_str <- paste(deparse(variable), collapse = " ")
    if (grepl("~\\s*0", f_str) || grepl("~\\s*1", f_str)) return(variable)

    if (model_required) {
      tryCatch({
        dat <- stats::model.frame(variable, data_model, na.action = NULL)
      },
      error = function(x) {
        cli::cli_abort('variable "{variable}" is not found in the data_model')
      })
    }

    tryCatch({
      dat <- stats::model.frame(variable, data_proj, na.action = NULL)
    },
    error = function(x) {
      cli::cli_abort('variable "{variable}" is not found in the data_proj')
    })
    return(variable)

  } else if (methods::is(variable, "character")) {
    if (model_required) {
      diff_model <- setdiff(variable, colnames(data_model))
      if (length(diff_model) > 0) {
        cli::cli_abort('variable "{diff_model[1]}" is not found in the data_model')
      }
    }
    diff_proj <- setdiff(variable, colnames(data_proj))
    if (length(diff_proj) > 0) {
      cli::cli_abort('variable "{diff_proj[1]}" is not found in the data_proj')
    }

    if (length(variable) > 1) {
      return(stats::as.formula(paste0("~", paste0(variable, collapse = " + "))))
    } else {
      return(stats::as.formula(paste0("~", variable)))
    }
  } else {
    cli::cli_abort('variable "{variable}" must be character or formula')
  }
}


has_random_effect <- function(formula) {
  any(grepl("\\|", deparse(formula)))
}
