# Projection Estimator with Random Forest Algorithm

**Kim and Rao (2012)**, the synthetic data obtained through the
model-assisted projection method can provide a useful tool for efficient
domain estimation when the size of the sample in survey B is much larger
than the size of sample in survey A.

The function projects estimated values from a small survey (survey A)
onto an independent large survey (survey B) using the random forest
classification algorithm. The two surveys are statistically independent,
but the projection relies on shared auxiliary variables. The process
includes data preprocessing, feature selection, model training, and
domain-specific estimation based on survey design principles "two stages
one phase". The function automatically selects standard estimation or
bias-corrected estimation based on the parameter `bias_correction`.

`bias_correction = TRUE` can only be used if there is `psu, ssu, strata`
on the `data_model`. If it doesn't, then it will automatically be
`bias_correction = FALSE`

## Usage

``` r
projection_randomforest(
  data_model,
  target_column,
  predictor_cols,
  data_proj,
  domain1,
  domain2,
  psu,
  ssu = NULL,
  strata = NULL,
  weights,
  split_ratio = 0.8,
  feature_selection = TRUE,
  bias_correction = FALSE
)
```

## Arguments

- data_model:

  The training dataset, consisting of auxiliary variables and the target
  variable.

- target_column:

  The name of the target column in the `data_model`.

- predictor_cols:

  A vector of predictor column names.

- data_proj:

  The data for projection (prediction), which needs to be projected
  using the trained model. It must contain the same auxiliary variables
  as the `data_model`

- domain1:

  Domain variables for survey estimation (e.g., "province")

- domain2:

  Domain variables for survey estimation (e.g., "regency")

- psu:

  Primary sampling units, representing the structure of the sampling
  frame.

- ssu:

  Secondary sampling units, representing the structure of the sampling
  frame (default is NULL).

- strata:

  Stratification variable, ensuring that specific subgroups are
  represented (default is NULL).

- weights:

  Weights used for the direct estimation from `data_model` and indirect
  estimation from `data_proj`.

- split_ratio:

  Proportion of data used for training (default is 0.8, meaning 80
  percent for training and 20 percent for validation).

- feature_selection:

  Selection of predictor variables (default is `TRUE`)

- bias_correction:

  Logical; if `TRUE`, then bias correction is applied, if `FALSE`, then
  bias correction is not applied. Default is `FALSE`.

## Value

A list containing the following elements:

- `model` The trained Random Forest model.

- `importance` Feature importance showing which features contributed
  most to the model's predictions.

- `train_accuracy` Accuracy of the model on the training set.

- `validation_accuracy` Accuracy of the model on the validation set.

- `validation_performance` Confusion matrix for the validation set,
  showing performance metrics like accuracy, precision, recall, etc.

- `data_proj` The projection data with predicted values.

if `bias_correction = FALSE`:

- `Domain1` Estimations for Domain 1, including estimated values,
  variance, and relative standard error (RSE).

- `Domain2` Estimations for Domain 2, including estimated values,
  variance, and relative standard error (RSE).

if `bias_correction = TRUE`:

- `Direct` Direct estimations for Domain 1, including estimated values,
  variance, and relative standard error (RSE).

- `Domain1_corrected_bias` Bias-corrected estimations for Domain 1,
  including estimated values, variance, and relative standard error
  (RSE).

- `Domain2_corrected_bias` Bias-corrected estimations for Domain 2,
  including estimated values, variance, and relative standard error
  (RSE).

## References

1.  Kim, J. K., & Rao, J. N. (2012). Combining data from two independent
    surveys: a model-assisted approach. Biometrika, 99(1), 85-100.

## Examples

``` r
# \donttest{
library(survey)
#> Loading required package: grid
#> Loading required package: Matrix
#> 
#> Attaching package: ‘Matrix’
#> The following objects are masked from ‘package:tidyr’:
#> 
#>     expand, pack, unpack
#> Loading required package: survival
#> 
#> Attaching package: ‘survey’
#> The following object is masked from ‘package:graphics’:
#> 
#>     dotchart
library(caret)
#> Loading required package: lattice
#> 
#> Attaching package: ‘caret’
#> The following object is masked from ‘package:survival’:
#> 
#>     cluster
#> The following objects are masked from ‘package:yardstick’:
#> 
#>     precision, recall, sensitivity, specificity
#> The following object is masked from ‘package:rsample’:
#> 
#>     calibration
#> The following object is masked from ‘package:purrr’:
#> 
#>     lift
library(dplyr)

data_A <- df_svy_A
data_B <- df_svy_B

# Get predictor variables from data_model
x_predictors <- data_A %>% select(5:19) %>% names()

# Run projection_randomforest with bias correction
rf_proj_corrected <- projection_randomforest(
                data_model = data_A,
                target_column = "Y",
                predictor_cols = x_predictors,
                data_proj = data_B,
                domain1 = "province",
                domain2 = "regency",
                psu = "num",
                ssu = NULL,
                strata = NULL,
                weights = "weight",
                feature_selection = TRUE,
                bias_correction = TRUE)
#> Info: Bias correction is enabled. Calculating indirect estimation with bias
#> correction.
#> Starting preprocessing...
#> Preprocessing completed. Starting data split...
#> Data split completed. Checking for missing values...
#> Feature selection (RFE) enabled. Starting RFE...
#> RFE completed. Features selected.
#> Features selected. Starting hyperparameter tuning...
#> Hyperparameter tuning completed. Training model...
#> note: only 7 unique complexity parameters in default grid. Truncating the grid to 7 .
#> 
#> Model training completed. Starting model evaluation...
#> Evaluation completed. Starting prediction on new data...
#> Prediction completed. Starting indirect estimation for domain...
#> Indirect estimation completed. Starting direct estimation...
#> Direct estimation completed. Starting bias correction estimation...
#> Bias-corrected estimation completed. Returning results...

rf_proj_corrected$Direct
#>    Estimation_Direct Variance  RSE
#> 31                64 0.000115 1.68
rf_proj_corrected$Domain1_corrected_bias
#>    Estimation_Domain1 Variance  RSE Est_corrected Var_corrected RSE_corrected
#> 31              68.74  2.7e-05 0.75         65.84       3.2e-05          0.86
rf_proj_corrected$Domain2_corrected_bias
#>       Estimation_Domain2 Variance  RSE Est_corrected Var_corrected
#> 31.1               66.30 0.001214 5.26         63.40      0.001440
#> 31.2               71.69 0.000927 4.25         68.79      0.001153
#> 31.3               68.61 0.000966 4.53         65.71      0.001192
#> 31.4               64.29 0.001093 5.14         61.39      0.001319
#> 31.5               64.21 0.001210 5.42         61.31      0.001436
#> 31.6               74.44 0.001057 4.37         71.54      0.001283
#> 31.7               66.03 0.001073 4.96         63.13      0.001299
#> 31.8               68.35 0.000992 4.61         65.45      0.001218
#> 31.9               57.87 0.001238 6.08         54.97      0.001464
#> 31.10              79.17 0.000764 3.49         76.27      0.000990
#> 31.11              70.17 0.001157 4.85         67.27      0.001383
#> 31.12              67.84 0.000961 4.57         64.94      0.001187
#> 31.13              67.19 0.001148 5.04         64.29      0.001374
#> 31.14              66.18 0.001081 4.97         63.28      0.001307
#> 31.15              65.70 0.001089 5.02         62.80      0.001315
#> 31.16              72.19 0.001188 4.77         69.29      0.001414
#> 31.17              65.32 0.001310 5.54         62.42      0.001536
#> 31.18              69.07 0.001101 4.80         66.17      0.001327
#> 31.19              71.65 0.001047 4.52         68.75      0.001273
#> 31.20              66.19 0.001066 4.93         63.29      0.001292
#> 31.21              77.08 0.000920 3.94         74.18      0.001146
#> 31.22              66.67 0.001043 4.85         63.77      0.001269
#> 31.23              73.04 0.000965 4.25         70.14      0.001191
#> 31.24              65.48 0.001148 5.17         62.58      0.001374
#> 31.25              74.09 0.000995 4.26         71.19      0.001221
#> 31.26              70.14 0.000993 4.49         67.24      0.001219
#> 31.27              68.87 0.001011 4.62         65.97      0.001237
#> 31.28              66.50 0.001098 4.98         63.60      0.001324
#> 31.29              69.61 0.001037 4.63         66.71      0.001263
#> 31.30              68.04 0.001121 4.92         65.14      0.001347
#> 31.31              63.29 0.001123 5.29         60.39      0.001349
#> 31.32              69.54 0.001075 4.72         66.64      0.001301
#> 31.33              69.89 0.001131 4.81         66.99      0.001357
#> 31.34              70.24 0.001020 4.55         67.34      0.001246
#> 31.35              68.11 0.001174 5.03         65.21      0.001400
#> 31.36              68.29 0.001056 4.76         65.39      0.001282
#> 31.37              69.00 0.001070 4.74         66.10      0.001296
#> 31.38              71.57 0.001033 4.49         68.67      0.001259
#> 31.39              70.33 0.000998 4.49         67.43      0.001224
#> 31.40              67.74 0.001175 5.06         64.84      0.001401
#>       RSE_corrected
#> 31.1           5.99
#> 31.2           4.94
#> 31.3           5.25
#> 31.4           5.92
#> 31.5           6.18
#> 31.6           5.01
#> 31.7           5.71
#> 31.8           5.33
#> 31.9           6.96
#> 31.10          4.13
#> 31.11          5.53
#> 31.12          5.31
#> 31.13          5.77
#> 31.14          5.71
#> 31.15          5.77
#> 31.16          5.43
#> 31.17          6.28
#> 31.18          5.51
#> 31.19          5.19
#> 31.20          5.68
#> 31.21          4.56
#> 31.22          5.59
#> 31.23          4.92
#> 31.24          5.92
#> 31.25          4.91
#> 31.26          5.19
#> 31.27          5.33
#> 31.28          5.72
#> 31.29          5.33
#> 31.30          5.63
#> 31.31          6.08
#> 31.32          5.41
#> 31.33          5.50
#> 31.34          5.24
#> 31.35          5.74
#> 31.36          5.48
#> 31.37          5.45
#> 31.38          5.17
#> 31.39          5.19
#> 31.40          5.77

# }
```
