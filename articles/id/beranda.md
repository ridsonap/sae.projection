# sae.projection: Estimasi Area Kecil dengan Menggabungkan Dua Survei Independen

[![CRAN
status](https://www.r-pkg.org/badges/version/sae.projection)](https://CRAN.R-project.org/package=sae.projection)
[![CRAN
downloads](https://cranlogs.r-pkg.org/badges/grand-total/sae.projection)](https://cran.r-project.org/package=sae.projection)
[![R-CMD-check](https://github.com/ridsonap/sae.projection/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/ridsonap/sae.projection/actions/workflows/R-CMD-check.yaml)

**sae.projection** menghasilkan estimasi area kecil dengan menggabungkan
dua survei independen melalui penduga proyeksi berbantuan model
(*model-assisted projection estimator*) dari Kim & Rao (2012). Paket ini
dibuat untuk situasi yang sering dijumpai di statistik resmi: ada survei
besar yang mencatat banyak variabel penyerta tetapi tidak mencatat
variabel yang ingin diestimasi, sementara survei lain yang jauh lebih
kecil mencatat keduanya.

------------------------------------------------------------------------

## Dua Survei, Dua Peran

|                       | Survei 1 (`data_proj`) | Survei 2 (`data_model`)       |
|:----------------------|:-----------------------|:------------------------------|
| Ukuran sampel         | Besar                  | Kecil                         |
| Variabel penyerta `x` | Ada                    | Ada                           |
| Variabel target `y`   | Tidak ada              | Ada                           |
| Peran                 | Sumber estimasi domain | Tempat model kerja diestimasi |

Penduga proyeksi bekerja dalam tiga langkah:

1.  Estimasi model kerja `E(y | x) = m(x, beta)` dengan data Survei 2,
    memakai penimbang Survei 2.
2.  Prediksi `y` untuk setiap unit Survei 1 dari nilai `x`-nya sendiri.
    Hasilnya disebut *nilai sintetis*.
3.  Agregasikan nilai sintetis ke tiap domain dengan penimbang Survei 1.

Karena estimasi domain dihitung dari sampel Survei 1 yang besar,
presisinya jauh lebih baik daripada estimasi langsung dari Survei 2. Kim
& Rao (2012) menunjukkan bahwa penduga total tetap tak bias terhadap
desain walaupun model kerjanya keliru, asalkan model yang diestimasi
memenuhi `jumlah w * (y - y_topi) di Survei 2 = 0`. Regresi linear,
regresi logistik, dan model rasio yang diestimasi dengan penimbang
survei memenuhi syarat ini.

------------------------------------------------------------------------

## Mengapa sae.projection?

- **Berbantuan model, bukan bergantung pada model**: model kerja
  diestimasi dengan penimbang Survei 2, sehingga penduga total tetap tak
  bias terhadap desain, entah modelnya benar atau tidak. Elemen
  `diagnostics` melaporkan syarat Kim & Rao (2012) tersebut.
- **Model kerja apa saja**: regresi linear, logistik, dan rasio, atau
  model `parsnip` apa pun seperti *random forest*, LightGBM, dan
  XGBoost, lengkap dengan *tuning* lewat validasi silang.
- **Varians yang jujur**: varians sudah memuat ketidakpastian dari model
  kerja yang diestimasi (varians replikasi Kim & Rao, 2012, Bagian 3),
  tidak hanya varians sampling Survei 1.
- **Koreksi bias untuk domain**: `bias_correction = TRUE` menambahkan
  residual tertimbang Survei 2 di setiap domain, sehingga estimasi
  domain terlindungi dari model kerja yang luput menangkap efek domain.
- **Penduga optimal sebagai pembanding**:
  [`optimal_estimator()`](https://ridsonap.github.io/sae.projection/reference/optimal_estimator.md)
  mengimplementasikan penduga dengan informasi penuh dari Kim & Rao
  (2012, Bagian 4).

------------------------------------------------------------------------

## Fungsi Utama

| Fungsi | Penduga | Kegunaan |
|:---|:---|:---|
| [`ma_projection()`](https://ridsonap.github.io/sae.projection/reference/ma_projection.md) | Penduga proyeksi dengan model kerja apa pun | Estimasi domain (area kecil) |
| [`optimal_estimator()`](https://ridsonap.github.io/sae.projection/reference/optimal_estimator.md) | Penduga optimal dengan informasi penuh | Total, domain besar, pembanding |
| [`projection_randomforest()`](https://ridsonap.github.io/sae.projection/reference/projection_randomforest.md) | Penduga proyeksi dengan *random forest* dan seleksi variabel | Banyak kandidat prediktor |

------------------------------------------------------------------------

## Instalasi

Pasang versi rilis dari CRAN:

``` r

install.packages("sae.projection")
```

atau versi pengembangan dari GitHub:

``` r

# install.packages("pak")
pak::pak("ridsonap/sae.projection")
```

------------------------------------------------------------------------

## Mulai Cepat

``` r

library(sae.projection)
library(dplyr)

svy2 <- df_svy22 |> filter(!is.na(income))  # Survei 2: y dan x
svy1 <- df_svy23 |> filter(!is.na(income))  # Survei 1: hanya x

fit <- ma_projection(
  income ~ age + sex + edu + disability,
  cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
  domain = c("PROV", "REGENCY"),
  working_model = linear_reg(),
  data_model = svy2,
  data_proj = svy1,
  nest = TRUE
)

fit$projection    # estimasi, varians, dan RSE tiap domain
fit$diagnostics   # syarat Kim & Rao (2012)
```

------------------------------------------------------------------------

## Dokumentasi

- [Memulai
  sae.projection](https://ridsonap.github.io/sae.projection/articles/id/ma_projection.md):
  metode, pilihan model kerja, cara membaca output, dan cara memilih
  penduga.
- [Studi Kasus: Pengeluaran Kabupaten dari Dua
  Survei](https://ridsonap.github.io/sae.projection/articles/id/case-study.md):
  populasi simulasi yang nilai benarnya diketahui, untuk membandingkan
  estimasi langsung, proyeksi, proyeksi terkoreksi, dan optimal.
- [Referensi
  fungsi](https://ridsonap.github.io/sae.projection/reference/index.md)
  (dalam bahasa Inggris).

------------------------------------------------------------------------

## Rujukan

Kim, J. K., & Rao, J. N. K. (2012). Combining data from two independent
surveys: a model-assisted approach. *Biometrika*, 99(1), 85–100.
<https://doi.org/10.1093/biomet/asr063>
