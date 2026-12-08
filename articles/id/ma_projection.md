# Memulai sae.projection

## Dua survei, satu tujuan

Banyak kantor statistik menjalankan survei besar yang mencatat
karakteristik demografi dan sosial-ekonomi, serta survei lain yang jauh
lebih kecil tetapi juga mencatat variabel yang mahal dikumpulkan,
misalnya pendapatan, pengeluaran, atau status kesehatan. Kalau hanya
memakai survei kecil, estimasi yang andal hanya bisa diperoleh untuk
domain besar. **sae.projection** menggabungkan kedua survei itu dengan
penduga proyeksi berbantuan model dari Kim & Rao (2012):

- **Survei 1** (`data_proj`): sampel besar yang hanya memuat variabel
  penyerta $`x`$, dengan penimbang $`w_{i1}`$.
- **Survei 2** (`data_model`): sampel kecil yang independen dari Survei
  1, memuat $`y`$ dan $`x`$, dengan penimbang $`w_{i2}`$.

Variabel penyerta harus diukur dengan cara yang sama di kedua survei.

## Penduga proyeksi

Model kerja $`E(y \mid x) = m(x, \beta)`$ diestimasi dengan data Survei
2. Model itu lalu dipakai untuk menghitung *nilai sintetis*
$`\tilde y_i = m(x_i, \hat\beta)`$ bagi setiap unit Survei 1. Penduga
proyeksi untuk total domain $`d`$ adalah

``` math
\hat Y_{d,p} = \sum_{i \in A_1} w_{i1}\, \delta_i(d)\, \tilde y_i ,
```

dengan $`\delta_i(d) = 1`$ bila unit $`i`$ termasuk domain $`d`$. Kim &
Rao (2012) menunjukkan bahwa penduga total populasi tak bias terhadap
desain secara asimtotik, entah model kerjanya benar atau tidak, asalkan
$`\hat\beta`$ memenuhi

``` math
\sum_{i \in A_2} w_{i2}\{y_i - m(x_i, \hat\beta)\} = 0. \qquad (*)
```

Syarat (*) terpenuhi oleh regresi linear dan regresi logistik yang
memuat intersep, serta oleh model rasio, selama modelnya diestimasi
dengan penimbang Survei 2. Karena itu
[`ma_projection()`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md)
selalu memakai penimbang Survei 2 sebagai* case weights\* saat
mengestimasi model kerja. Variansnya kira-kira $`V_1 + V_2`$: $`V_1`$
berasal dari Survei 1 dan $`V_2`$ dari Survei 2. Karena $`n_2`$ jauh
lebih kecil daripada $`n_1`$, biasanya $`V_2`$ yang dominan, dan
nilainya kecil bila model kerja memprediksi $`y`$ dengan baik.

Untuk **domain**, syarat (\*) saja belum cukup. Penduga domain baru tak
bias bila residual $`y_i - m(x_i, \beta)`$ tidak berkaitan dengan
keanggotaan domain, dan ini adalah asumsi model. Bila asumsi itu
meragukan, `bias_correction = TRUE` menambahkan residual tertimbang
Survei 2 di domain tersebut,
$`\sum_{A_2} w_{i2}\delta_i(d)(y_i - \tilde y_i)`$. Penduga domain
menjadi konsisten terhadap desain, dengan konsekuensi variansnya lebih
besar.

## Data

Paket ini menyertakan dua contoh survei dari satu provinsi, `df_svy22`
dan `df_svy23`. Di sini `df_svy22` berperan sebagai Survei 2 dan
`df_svy23` sebagai Survei 1. Variabel `income` pada `df_svy23` dibuang
supaya perannya jelas.

``` r

library(sae.projection)
library(dplyr)

svy2_income <- df_svy22 |> filter(!is.na(income))
svy1_income <- df_svy23 |> filter(!is.na(income)) |> select(-income)
```

## Model kerja regresi linear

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

Arti kolom pada `projection`:

| Kolom | Arti |
|:---|:---|
| `ypr` | Estimasi proyeksi (rata-rata domain secara bawaan; pakai `summary_function = "total"` untuk total) |
| `var_ypr` | Estimasi varians, `var_proj + var_model` |
| `rse_ypr` | Galat baku relatif (RSE), dalam persen |
| `var_proj` | Komponen dari Survei 1, dengan nilai sintetis dianggap tetap |
| `var_model` | Komponen dari Survei 2: varians replikasi akibat model kerja yang diestimasi, atau varians suku koreksi bias |
| `corrected` | Apakah koreksi bias diterapkan pada domain tersebut |

`var_model` dihitung dengan mengestimasi ulang model kerja pada
`var_replicates` replikasi bootstrap Survei 2 (Kim & Rao, 2012, Bagian
3). Waktu komputasinya bertambah seiring `var_replicates` (bawaannya
100).

Elemen `diagnostics` memeriksa syarat (\*). `rel_sum_w_resid` adalah
jumlah tertimbang residual Survei 2 dibagi jumlah tertimbang $`y`$.
Nilainya seharusnya nol, terlepas dari galat pembulatan:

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

## Model kerja regresi logistik untuk variabel biner

Untuk variabel biner, estimasi proyeksi rata-rata domain adalah estimasi
proporsi. Model kerjanya regresi logistik, dan nilai sintetisnya berupa
peluang hasil prediksi.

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

## Model kerja rasio

Model rasio $`y_i = \beta x_i + e_i`$ dengan $`V(e_i) \propto x_i`$
cocok untuk variabel yang kurang lebih sebanding dengan suatu variabel
penyerta bernilai positif, misalnya produksi dan luas panen. Gunakan
[`linear_reg()`](https://parsnip.tidymodels.org/reference/linear_reg.html),
formula tanpa intersep, dan `model_variance = ~x`. Estimasinya
$`\hat\beta = \sum_{A_2} w_{i2} y_i / \sum_{A_2} w_{i2} x_i`$, sehingga
syarat (\*) terpenuhi walaupun tanpa intersep, dan penduga proyeksi
untuk total sama dengan penduga rasio klasik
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

## Koreksi bias untuk domain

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

Estimasi yang sudah dikoreksi konsisten terhadap desain untuk setiap
domain yang punya sampel di Survei 2, tetapi variansnya bergantung pada
besar sampel Survei 2 di domain itu. Domain tanpa sampel Survei 2 tetap
memakai estimasi yang belum dikoreksi; fungsi akan memberi peringatan
dan kolom `corrected` bernilai `FALSE`. [Studi
kasus](https://ridsonap.github.io/sae.projection/articles/id/case-study.md)
menunjukkan kapan koreksi ini sepadan dengan kenaikan variansnya.

## Model kerja *machine learning*

Model `parsnip` apa pun bisa dijadikan model kerja. Parameter yang
ditandai [`tune()`](https://hardhat.tidymodels.org/reference/tune.html)
dipilih lewat validasi silang pada Survei 2 (`cv_folds`, `tuning_grid`,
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

Pada umumnya model *machine learning* tidak memenuhi syarat (*),
sehingga penduga proyeksi bisa bias terhadap desain, bahkan untuk total.
Periksa `diagnostics$rel_sum_w_resid`, dan sebaiknya pakai
`bias_correction = TRUE` untuk model jenis ini.* Engine\* yang tidak
mendukung *case weights* diestimasi tanpa penimbang survei, disertai
peringatan.

## Penduga optimal

Kim & Rao (2012, Bagian 4) juga memberikan penduga dengan informasi
penuh. Total $`x`$ dari kedua survei digabung dengan kuadrat terkecil
terampat (GLS),

``` math
\tilde X_{opt} = \hat X_2 + K(\hat X_1 - \hat X_2), \qquad K = V_2 (V_1 + V_2)^{-1},
```

lalu penimbang Survei 2 dikalibrasi ke $`\tilde X_{opt}`$. Estimasi
domain memakai penimbang Survei 2 hasil kalibrasi, sehingga hanya
dihitung dari sampel Survei 2 di domain tersebut.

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

## Memilih penduga

| Tujuan | Penduga yang disarankan |
|:---|:---|
| Domain kecil, model kerja baik | [`ma_projection()`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md) |
| Domain kecil, model kerja mungkin tidak menangkap efek domain | `ma_projection(bias_correction = TRUE)` |
| Total populasi atau domain besar | [`optimal_estimator()`](https://ridsonap.github.io/sae.projection/reference/optimal_estimator.md), atau [`ma_projection()`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md) dengan seluruh populasi sebagai satu domain |
| Banyak kandidat prediktor, hubungan nonlinear | [`ma_projection()`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md) dengan model *machine learning* dan `bias_correction = TRUE` |

## Rujukan

Kim, J. K., & Rao, J. N. K. (2012). Combining data from two independent
surveys: a model-assisted approach. *Biometrika*, 99(1), 85–100.
<https://doi.org/10.1093/biomet/asr063>
