# Studi Kasus: Pengeluaran Kabupaten dari Dua Survei

Studi kasus ini mengestimasi rata-rata pengeluaran per kapita rumah
tangga di 40 kabupaten. Ada survei besar yang mencatat karakteristik
rumah tangga tetapi tidak mencatat pengeluaran, dan survei kecil yang
mencatat keduanya. Datanya hasil simulasi, jadi rata-rata sebenarnya di
setiap kabupaten diketahui dan semua penduga bisa dibandingkan dengan
nilai itu.

``` r

library(sae.projection)
library(dplyr)
library(ggplot2)
```

## Populasi dengan nilai sebenarnya yang diketahui

Populasinya terdiri atas 40 kabupaten, masing-masing berisi 3.000 sampai
8.000 rumah tangga. Pengeluaran per kapita (dalam ribu rupiah)
dipengaruhi lama sekolah kepala rumah tangga, jumlah anggota rumah
tangga, status perkotaan, dan kovariat tingkat kabupaten `ntl` (misalnya
indeks cahaya malam hari). Setiap kabupaten juga punya efek sendiri,
`v`, yang **tidak bisa dijelaskan oleh kovariat mana pun**. Kondisi
seperti ini lazim di data nyata.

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

## Dua survei yang independen

Kedua survei distratifikasi menurut kabupaten, dan rumah tangga dipilih
dengan pengambilan sampel acak sederhana. Survei 1 mengambil 400 rumah
tangga per kabupaten tanpa mencatat pengeluaran, sedangkan Survei 2
hanya mengambil 15 rumah tangga per kabupaten.

``` r

draw <- function(n_d) {
  idx <- unlist(lapply(split(seq_len(N), pop$kab), function(i) sample(i, n_d)))
  s <- pop[idx, c("kab", "N_d", "ntl", "urban", "school", "hhsize", "exp")]
  s$w <- s$N_d / n_d
  s
}
svy1 <- draw(400) |> select(-exp)   # survei besar, tanpa pengeluaran
svy2 <- draw(15)                     # survei kecil, dengan pengeluaran
c(n1 = nrow(svy1), n2 = nrow(svy2))
#>    n1    n2 
#> 16000   600
```

## Empat penduga

**Penduga langsung**, hanya dari Survei 2:

``` r

des2 <- survey::svydesign(ids = ~1, strata = ~kab, weights = ~w, data = svy2)
direct <- survey::svyby(~exp, ~kab, des2, survey::svymean)
```

**Penduga proyeksi** dengan model kerja regresi linear, dan versi yang
sama dengan **koreksi bias**:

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

**Penduga optimal** dari Kim & Rao (2012, Bagian 4):

``` r

opt <- optimal_estimator(
  fm, cluster_ids = ~1, weight = "w", strata = "kab", domain = "kab",
  data_model = svy2, data_proj = svy1
)
```

## Dibandingkan dengan nilai sebenarnya

``` r

results <- bind_rows(
  tibble(kab = direct$kab, penduga = "Langsung", est = direct$exp, se = direct$se),
  tibble(kab = proj$projection$kab, penduga = "Proyeksi",
         est = proj$projection$ypr, se = sqrt(proj$projection$var_ypr)),
  tibble(kab = proj_bc$projection$kab, penduga = "Proyeksi terkoreksi bias",
         est = proj_bc$projection$ypr, se = sqrt(proj_bc$projection$var_ypr)),
  tibble(kab = opt$estimate$kab, penduga = "Optimal",
         est = opt$estimate$yopt, se = sqrt(opt$estimate$var_yopt))
) |>
  left_join(truth, by = "kab") |>
  mutate(penduga = factor(penduga, levels = unique(penduga)))

summary_tab <- results |>
  group_by(penduga) |>
  summarise(
    `Rata-rata galat relatif absolut (%)` = 100 * mean(abs(est / truth - 1)),
    `Rata-rata RSE (%)` = 100 * mean(se / est),
    `Selang 95% memuat nilai sebenarnya (%)` = 100 * mean(abs(est - truth) < 1.96 * se)
  )
knitr::kable(rename(summary_tab, Penduga = penduga), digits = 1,
             format.args = list(decimal.mark = ","))
```

| Penduga | Rata-rata galat relatif absolut (%) | Rata-rata RSE (%) | Selang 95% memuat nilai sebenarnya (%) |
|:---|---:|---:|---:|
| Langsung | 9,7 | 11,6 | 90,0 |
| Proyeksi | 5,8 | 2,6 | 47,5 |
| Proyeksi terkoreksi bias | 7,6 | 9,2 | 90,0 |
| Optimal | 9,9 | 11,7 | 90,0 |

``` r

ggplot(results, aes(truth, est)) +
  geom_abline(colour = "grey50", linetype = "dashed") +
  geom_pointrange(aes(ymin = est - 1.96 * se, ymax = est + 1.96 * se), size = 0.2) +
  facet_wrap(~penduga) +
  labs(x = "Rata-rata kabupaten yang sebenarnya", y = "Estimasi dan selang 95%") +
  theme_minimal()
```

![Estimasi rata-rata 40 kabupaten terhadap rata-rata sebenarnya untuk
keempat penduga. Estimasi proyeksi berada dekat garis diagonal dengan
selang yang sempit; estimasi langsung dan optimal tersebar
lebar.](case-study_files/figure-html/plot-1.png)

## Apa yang terlihat dari hasilnya

- **Penduga langsung** tidak bias tetapi kurang presisi. Dengan 15 rumah
  tangga per kabupaten, rata-rata RSE-nya 11,6%.
- **Penduga proyeksi** punya galat paling kecil (5,8%, dibandingkan 9,7%
  pada penduga langsung) dan rata-rata RSE hanya 2,6%. Namun selangnya
  hanya memuat nilai sebenarnya di 48% kabupaten. Efek kabupaten `v`
  tidak ada dalam model kerja, sehingga setiap estimasi proyeksi membawa
  bias desain yang tidak tercermin dalam variansnya. Hal inilah yang
  diingatkan Kim & Rao (2012): penduga proyeksi untuk domain baru tak
  bias bila residualnya tidak berkaitan dengan domain.
- **Penduga proyeksi terkoreksi bias** menghilangkan bias tersebut.
  Galatnya (7,6%) masih lebih kecil daripada penduga langsung, dan
  selangnya mendekati cakupan nominal (90%). Konsekuensinya, RSE-nya
  (9,2%) mencerminkan kecilnya sampel Survei 2 di setiap kabupaten.
- **Penduga optimal** hanya memakai sampel Survei 2 di setiap kabupaten,
  jadi untuk domain kecil perilakunya mirip penduga langsung. Penduga
  ini memang dirancang untuk total dan domain besar.

Angka-angka ini berasal dari satu sampel simulasi. Fungsinya
menggambarkan perilaku tiap penduga, bukan mengukurnya secara presisi.

## Saran praktis

1.  Cari variabel penyerta yang menjelaskan perbedaan **antardomain**,
    misalnya kovariat tingkat domain (di sini `ntl`). Makin baik
    variabel itu menjelaskan efek domain, makin kecil bias penduga
    proyeksi murni.
2.  Laporkan estimasi proyeksi tanpa koreksi hanya bila Anda yakin model
    kerja sudah menangkap efek domain. Kalau tidak, gunakan
    `bias_correction = TRUE`, atau bandingkan keduanya: selisih yang
    besar menandakan ada efek domain yang luput dari model.
3.  Periksa `diagnostics$rel_sum_w_resid`, terutama bila memakai model
    kerja *machine learning*.
4.  Untuk rata-rata (atau total) populasi, efek domain saling
    meniadakan, sehingga penduga proyeksi dan penduga optimal sama-sama
    dekat dengan nilai sebenarnya:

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
c(sebenarnya = mean(pop$exp), proyeksi = p_all$projection$ypr, optimal = o_all$estimate$yopt)
#> sebenarnya   proyeksi    optimal 
#>   586.1583   580.6141   580.7117
```

## Rujukan

Kim, J. K., & Rao, J. N. K. (2012). Combining data from two independent
surveys: a model-assisted approach. *Biometrika*, 99(1), 85–100.
<https://doi.org/10.1093/biomet/asr063>
