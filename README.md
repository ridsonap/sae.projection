
# sae.projection

<!-- badges: start -->

[![CRAN
status](https://www.r-pkg.org/badges/version/sae.projection)](https://CRAN.R-project.org/package=sae.projection)
[![CRAN
downloads](https://cranlogs.r-pkg.org/badges/grand-total/sae.projection)](https://cran.r-project.org/package=sae.projection)
[![R-CMD-check](https://github.com/ridsonap/sae.projection/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/ridsonap/sae.projection/actions/workflows/R-CMD-check.yaml)

<!-- badges: end -->

**sae.projection** combines two independent surveys to produce small
area estimates with the model-assisted projection estimator of Kim & Rao
(2012). Survey 1 is a large sample that only has the auxiliary
variables; Survey 2 is a smaller sample that has both the variable of
interest and the auxiliary variables. A working model fitted on Survey 2
predicts the variable of interest for every unit of Survey 1, and the
predictions are aggregated to the domains with the Survey 1 weights.

Documentation in English and Bahasa Indonesia:
<https://ridsonap.github.io/sae.projection/>

## Features

- `ma_projection()`: projection estimator with linear, logistic and
  ratio working models, or any `parsnip` model (random forest, LightGBM,
  XGBoost, …). The working model is fitted with the Survey 2 weights,
  and the variance includes the uncertainty of the working model
  (replication variance of Kim & Rao, 2012, Section 3).
- `optimal_estimator()`: full-information optimal estimator of Kim & Rao
  (2012, Section 4), useful for totals, large domains and as a
  benchmark.
- `projection_randomforest()`: projection estimator with a random forest
  working model and feature selection.

## Authors

Ridson Al Farizal P (maintainer), Azka Ubaidillah, Silvi Ajeng Larasati,
Amelia Rahayu

## Installation

Install the released version from CRAN:

``` r
install.packages("sae.projection")
```

or the development version from
[GitHub](https://github.com/ridsonap/sae.projection):

``` r
# install.packages("pak")
pak::pak("ridsonap/sae.projection")
```

## Example

This is a basic example which shows you how to solve a common problem:

``` r
library(sae.projection)
#> Loading required package: tidymodels
#> ── Attaching packages ────────────────────────────────────── tidymodels 1.5.0 ──
#> ✔ broom        1.0.13     ✔ recipes      1.3.3 
#> ✔ dials        1.4.4      ✔ rsample      1.3.2 
#> ✔ dplyr        1.2.1      ✔ tailor       0.1.0 
#> ✔ ggplot2      4.0.4      ✔ tidyr        1.3.2 
#> ✔ infer        1.1.0      ✔ tune         2.1.0 
#> ✔ modeldata    1.5.1      ✔ workflows    1.3.0 
#> ✔ parsnip      1.6.0      ✔ workflowsets 1.1.1 
#> ✔ purrr        1.2.2      ✔ yardstick    1.4.0
#> ── Conflicts ───────────────────────────────────────── tidymodels_conflicts() ──
#> ✖ purrr::discard() masks scales::discard()
#> ✖ dplyr::filter()  masks stats::filter()
#> ✖ dplyr::lag()     masks stats::lag()
#> ✖ recipes::step()  masks stats::step()
library(dplyr)
```

## Regression

### Data

``` r
df_svy22_income <- df_svy22 %>% filter(!is.na(income))
df_svy23_income <- df_svy23 %>% filter(!is.na(income))
```

### Linear Regression Model

``` r
lm_proj <- ma_projection(
  income ~ age + sex + edu + disability,
  cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
  domain = c("PROV", "REGENCY"),
  working_model = linear_reg(),
  data_model = df_svy22_income,
  data_proj = df_svy23_income,
  nest = TRUE
)

lm_proj$projection
#>    PROV REGENCY     ypr   var_ypr   rse_ypr var_proj var_model corrected
#> 1    40       1 2160391 460277533 0.9930645  7955277 452322256     FALSE
#> 2    40       2 2157362 439162231 0.9713808  7262714 431899516     FALSE
#> 3    40       3 2155646 428069687 0.9597977  5847790 422221897     FALSE
#> 4    40       4 2159987 458553850 0.9913889  5974251 452579599     FALSE
#> 5    40       5 2160256 459282648 0.9920526  6791216 452491432     FALSE
#> 6    40       6 2157938 455889032 0.9894426  8608919 447280113     FALSE
#> 7    40       7 2156655 450478774 0.9841391  6178194 444300580     FALSE
#> 8    40       8 2159588 455551224 0.9883203  4942387 450608837     FALSE
#> 9    40       9 2161010 471246665 1.0045404  5960326 465286339     FALSE
#> 10   40      10 2158304 480942055 1.0160936  6657111 474284944     FALSE
#> 11   40      11 2158419 451847655 0.9848277  6163815 445683840     FALSE
#> 12   40      12 2157107 447817328 0.9810220  6920900 440896429     FALSE
#> 13   40      13 2155413 427143877 0.9588632  6685579 420458298     FALSE
#> 14   40      14 2157280 444825193 0.9776609  6782526 438042667     FALSE
#> 15   40      15 2158411 446300496 0.9787677  6700993 439599503     FALSE
#> 16   40      16 2154922 444359617 0.9782180  6643559 437716058     FALSE
#> 17   40      17 2158594 453813214 0.9868874  5506882 448306332     FALSE
#> 18   40      18 2154476 431113639 0.9637275  6951132 424162507     FALSE
#> 19   40      19 2157314 444689885 0.9774968  6537525 438152359     FALSE
#> 20   40      20 2158461 441351180 0.9733028  4913188 436437992     FALSE
#> 21   40      21 2160236 457652385 0.9902997  5865330 451787055     FALSE
#> 22   40      22 2161854 462861162 0.9951740  6299686 456561476     FALSE
#> 23   40      23 2155710 438631166 0.9715374  7126406 431504759     FALSE
#> 24   40      24 2161773 459401499 0.9914851  6704115 452697384     FALSE
#> 25   40      25 2156997 443897404 0.9767688  7417891 436479513     FALSE
#> 26   40      26 2158667 455487470 0.9886728  6425998 449061473     FALSE
#> 27   40      27 2155416 441341202 0.9746669  6250929 435090273     FALSE
#> 28   40      28 2156044 447282528 0.9809193  5900430 441382099     FALSE
#> 29   40      29 2159930 459629500 0.9925771  5956803 453672697     FALSE
#> 30   40      30 2155239 427061829 0.9588486  6901309 420160521     FALSE
#> 31   40      31 2157817 438587035 0.9705396  6111376 432475658     FALSE
#> 32   40      32 2159594 469262590 1.0030806  8336832 460925758     FALSE
#> 33   40      33 2156298 447118330 0.9806240  7271978 439846353     FALSE
#> 34   40      34 2157280 473030565 1.0081799  7515354 465515211     FALSE
#> 35   40      35 2157417 447900535 0.9809720  6783495 441117040     FALSE
#> 36   40      36 2159174 454100919 0.9869349  7642238 446458681     FALSE
#> 37   40      37 2156308 437882778 0.9704389  6384555 431498223     FALSE
#> 38   40      38 2159572 454006974 0.9866511  6181260 447825713     FALSE
#> 39   40      39 2159062 450684433 0.9832661  6260563 444423870     FALSE
#> 40   40      40 2156493 433754810 0.9657708  7720855 426033955     FALSE
#> 41   40      41 2157431 431524380 0.9628656  5878146 425646234     FALSE
#> 42   40      42 2158047 446042756 0.9786499  6832872 439209884     FALSE
#> 43   40      43 2157699 440083661 0.9722475  6771713 433311948     FALSE
#> 44   40      44 2160672 460856366 0.9935595  6017048 454839318     FALSE
#> 45   40      45 2159534 455017024 0.9877655  6087148 448929876     FALSE
#> 46   40      46 2160146 469702301 1.0032940  7870214 461832087     FALSE
#> 47   40      47 2158003 453799604 0.9871428  6276461 447523143     FALSE
#> 48   40      48 2154890 444228341 0.9780883  5707022 438521320     FALSE
#> 49   40      49 2152900 432977543 0.9665156  6942836 426034706     FALSE
#> 50   40      50 2158511 453369003 0.9864422  6696941 446672062     FALSE
#> 51   40      51 2156207 441737035 0.9747461  6724329 435012705     FALSE
#> 52   40      52 2157556 443067245 0.9756023  6091422 436975823     FALSE
#> 53   40      53 2160382 452880628 0.9850571  5922139 446958489     FALSE
#> 54   40      54 2158257 455647882 0.9890346  5253484 450394398     FALSE
#> 55   40      55 2155114 439327567 0.9725769  8161297 431166270     FALSE
#> 56   40      56 2159206 456833715 0.9898857  7150767 449682949     FALSE
#> 57   40      57 2157377 445290513 0.9781280  6038329 439252184     FALSE
#> 58   40      58 2154866 435899108 0.9688863  7926789 427972319     FALSE
#> 59   40      59 2155646 460807961 0.9958238  6156760 454651200     FALSE
#> 60   40      60 2153507 426986261 0.9595348  5817916 421168345     FALSE
#> 61   40      61 2158847 449873200 0.9824786  5594405 444278796     FALSE
#> 62   40      62 2152091 414763256 0.9463234  7389399 407373857     FALSE
#> 63   40      63 2156107 437579758 0.9701931  5684007 431895750     FALSE
#> 64   40      64 2153624 420226881 0.9518577  6602454 413624427     FALSE
#> 65   40      65 2156336 433535318 0.9655969  5657658 427877660     FALSE
#> 66   40      66 2157355 456848013 0.9907503  6384725 450463288     FALSE
#> 67   40      67 2156194 432689215 0.9647176  6158384 426530831     FALSE
#> 68   40      68 2157346 446607200 0.9795871  6523371 440083829     FALSE
#> 69   40      69 2156681 449450055 0.9830027  8315587 441134468     FALSE
#> 70   40      70 2159348 467128567 1.0009115  6872127 460256440     FALSE
#> 71   40      71 2159326 456270938 0.9892208  6947268 449323670     FALSE
#> 72   40      72 2159404 458482875 0.9915797  6916061 451566814     FALSE
#> 73   40      73 2156048 441466128 0.9745189  6744087 434722040     FALSE
#> 74   40      74 2154611 442401916 0.9762019  7770024 434631892     FALSE
#> 75   40      75 2158259 444873321 0.9772700  7006458 437866863     FALSE
#> 76   40      76 2153819 428195453 0.9607531  5569912 422625542     FALSE
#> 77   40      77 2157714 444805988 0.9774428  9242639 435563349     FALSE
#> 78   40      78 2161144 467633378 1.0006198  7725635 459907742     FALSE
#> 79   40      79 2154482 422490859 0.9540381  5853704 416637155     FALSE
```

### Ratio Model

The ratio working model `y = beta * x + e` with `V(e)` proportional to
`x` is fitted without intercept and with `model_variance = ~x`:

``` r
ratio_proj <- ma_projection(
  income ~ 0 + age,
  cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
  domain = c("PROV", "REGENCY"),
  working_model = linear_reg(),
  data_model = df_svy22_income,
  data_proj = df_svy23_income,
  model_variance = ~age,
  nest = TRUE
)

ratio_proj$projection
#>    PROV REGENCY     ypr    var_ypr  rse_ypr   var_proj var_model corrected
#> 1    40       1 2110287 3223943495 2.690619 2776646695 447296800     FALSE
#> 2    40       2 2163972 3236593646 2.629011 2766249181 470344465     FALSE
#> 3    40       3 2094920 2749065942 2.502794 2308259635 440806307     FALSE
#> 4    40       4 2123639 3054393771 2.602447 2601418879 452974893     FALSE
#> 5    40       5 2257386 3094641188 2.464332 2582812595 511828593     FALSE
#> 6    40       6 2216103 2970032496 2.459182 2476753454 493279043     FALSE
#> 7    40       7 2286590 2963871965 2.380902 2438714768 525157197     FALSE
#> 8    40       8 2134873 2513299773 2.348281 2055519791 457779982     FALSE
#> 9    40       9 2033896 2905529519 2.650232 2490030151 415499369     FALSE
#> 10   40      10 2148711 3054978810 2.572327 2591245093 463733717     FALSE
#> 11   40      11 2159312 3029054010 2.548814 2560733062 468320948     FALSE
#> 12   40      12 2157712 2616790000 2.370778 2149162639 467627361     FALSE
#> 13   40      13 2159454 2751634397 2.429133 2283251683 468382714     FALSE
#> 14   40      14 2181074 2798495124 2.425447 2320686851 477808273     FALSE
#> 15   40      15 2149513 2348706375 2.254625 1884626217 464080158     FALSE
#> 16   40      16 2240100 2849739054 2.383061 2345719153 504019901     FALSE
#> 17   40      17 2132720 2838956480 2.498305 2382099123 456857357     FALSE
#> 18   40      18 2185796 2517055077 2.295286 2037175854 479879223     FALSE
#> 19   40      19 2064645 2561676910 2.451414 2133519200 428157710     FALSE
#> 20   40      20 2132033 2574170017 2.379714 2117607219 456562798     FALSE
#> 21   40      21 2095874 2773903195 2.512931 2332695532 441207663     FALSE
#> 22   40      22 2186157 2476511032 2.276348 1996473039 480037994     FALSE
#> 23   40      23 2130906 3232676445 2.668190 2776595876 456080569     FALSE
#> 24   40      24 2193639 2642896228 2.343554 2159566994 483329234     FALSE
#> 25   40      25 2092910 2197388015 2.239767 1757427442 439960574     FALSE
#> 26   40      26 2148821 2785024332 2.455920 2321242802 463781531     FALSE
#> 27   40      27 2191084 2457209226 2.262361 1975005049 482204177     FALSE
#> 28   40      28 2185342 2621763170 2.343027 2142083085 479680085     FALSE
#> 29   40      29 2187557 2898739259 2.461190 2418086307 480652952     FALSE
#> 30   40      30 2147260 2661688066 2.402669 2198580217 463107850     FALSE
#> 31   40      31 2156723 2606138150 2.367033 2138939399 467198750     FALSE
#> 32   40      32 2125074 2975049499 2.566687 2521462061 453587438     FALSE
#> 33   40      33 2101342 2392577622 2.327750 1949064879 443512743     FALSE
#> 34   40      34 2105226 3145464925 2.664058 2700310773 445154152     FALSE
#> 35   40      35 2144405 2732518615 2.437669 2270641472 461877143     FALSE
#> 36   40      36 2107724 2679641466 2.455979 2233430409 446211057     FALSE
#> 37   40      37 2168498 2715892576 2.403241 2243578648 472313928     FALSE
#> 38   40      38 2185041 2523498224 2.299016 2043950323 479547901     FALSE
#> 39   40      39 2151689 2611281504 2.374911 2146261241 465020263     FALSE
#> 40   40      40 2131061 3083355695 2.605650 2627209146 456146549     FALSE
#> 41   40      41 2166814 2280300090 2.203811 1808719227 471580863     FALSE
#> 42   40      42 2178311 2517365483 2.303315 2040767118 476598364     FALSE
#> 43   40      43 2057713 2229958795 2.294899 1804671597 425287198     FALSE
#> 44   40      44 2130500 2681203482 2.430431 2225296753 455906729     FALSE
#> 45   40      45 2184178 2423063834 2.253691 1943894490 479169344     FALSE
#> 46   40      46 2076657 2941491166 2.611675 2508337276 433153890     FALSE
#> 47   40      47 2105111 2529084301 2.388948 2083978976 445105325     FALSE
#> 48   40      48 2234628 2656462433 2.306463 2154901802 501560631     FALSE
#> 49   40      49 2253003 3123951268 2.480792 2614108568 509842700     FALSE
#> 50   40      50 2155804 2727206726 2.422422 2260406252 466800475     FALSE
#> 51   40      51 2213520 2517780380 2.266864 2025650305 492130076     FALSE
#> 52   40      52 2179117 2327225595 2.213802 1850274441 476951154     FALSE
#> 53   40      53 2129086 2716836739 2.448153 2261534920 455301819     FALSE
#> 54   40      54 2154142 2665030316 2.396497 2198949367 466080949     FALSE
#> 55   40      55 2162438 3044610273 2.551656 2574932368 469677905     FALSE
#> 56   40      56 2108688 3118846608 2.648407 2672227291 446619317     FALSE
#> 57   40      57 2107656 2642154510 2.438818 2195972489 446182021     FALSE
#> 58   40      58 2232399 2642939631 2.302882 2142379213 500560418     FALSE
#> 59   40      59 2260080 2604576723 2.258109 2091526060 513050664     FALSE
#> 60   40      60 2083624 2824090739 2.550468 2388025416 436065323     FALSE
#> 61   40      61 2262579 2945007535 2.398499 2430821507 514186028     FALSE
#> 62   40      62 2132955 2897311949 2.523574 2440354117 456957832     FALSE
#> 63   40      63 2108209 3120067740 2.649527 2673651394 446416345     FALSE
#> 64   40      64 2218475 2874396721 2.416678 2380061211 494335511     FALSE
#> 65   40      65 2178903 2596703671 2.338693 2119846032 476857639     FALSE
#> 66   40      66 2116796 3142499026 2.648247 2692438568 450060459     FALSE
#> 67   40      67 2178007 2893287254 2.469656 2416821877 476465377     FALSE
#> 68   40      68 2146680 3070241065 2.581184 2607383560 462857505     FALSE
#> 69   40      69 2150875 3007180093 2.549556 2542511592 464668501     FALSE
#> 70   40      70 2164152 2192864507 2.163805 1722441660 470422847     FALSE
#> 71   40      71 2132159 2860089115 2.508246 2403472089 456617027     FALSE
#> 72   40      72 2101568 2862172185 2.545684 2418564043 443608142     FALSE
#> 73   40      73 2118503 2386821742 2.306115 1936035233 450786509     FALSE
#> 74   40      74 2130167 2693089265 2.436193 2237325167 455764098     FALSE
#> 75   40      75 2126320 2697196070 2.442461 2243076715 454119355     FALSE
#> 76   40      76 2127761 2429080866 2.316318 1974345679 454735187     FALSE
#> 77   40      77 2187113 2882819774 2.454921 2402361961 480457813     FALSE
#> 78   40      78 2067689 2834323465 2.574776 2404902336 429421129     FALSE
#> 79   40      79 2101194 2698279850 2.472164 2254829250 443450599     FALSE
```

### Optimal Estimator

``` r
opt <- optimal_estimator(
  income ~ age + sex + edu + disability,
  cluster_ids = "PSU", weight = "WEIGHT", strata = "STRATA",
  domain = "PROV",
  data_model = df_svy22_income,
  data_proj = df_svy23_income,
  nest = TRUE
)

opt$estimate
#>   PROV    yopt  var_yopt  rse_yopt var_survey1 var_survey2 n_model
#> 1   40 2157365 449033629 0.9822358    18755.78   449014873   42612
```

## Classification

### Data

``` r
df_svy22_neet <- df_svy22 %>%
  filter(between(age, 15, 24))
df_svy23_neet <- df_svy23 %>%
  filter(between(age, 15, 24))
```

### Logistic Regression

``` r
lr_proj <- ma_projection(
  formula = neet ~ sex + edu + disability,
  cluster_ids = "PSU",
  weight = "WEIGHT",
  strata = "STRATA",
  domain = c("PROV", "REGENCY"),
  working_model = logistic_reg(),
  data_model = df_svy22_neet,
  data_proj = df_svy23_neet,
  nest = TRUE
)

lr_proj$projection
#>    PROV REGENCY       ypr      var_ypr  rse_ypr     var_proj    var_model
#> 1    40       1 0.5074059 4.226615e-05 1.281271 1.298389e-06 4.096777e-05
#> 2    40       2 0.5081824 4.452261e-05 1.313018 1.512750e-06 4.300986e-05
#> 3    40       3 0.5063434 4.124105e-05 1.268293 1.021391e-06 4.021966e-05
#> 4    40       4 0.5070284 4.155015e-05 1.271318 9.858913e-07 4.056426e-05
#> 5    40       5 0.5069067 4.192390e-05 1.277329 1.432701e-06 4.049120e-05
#> 6    40       6 0.5085300 4.635327e-05 1.338824 1.615897e-06 4.473738e-05
#> 7    40       7 0.5071357 4.341521e-05 1.299262 1.752653e-06 4.166256e-05
#> 8    40       8 0.5071176 4.255446e-05 1.286364 1.100177e-06 4.145428e-05
#> 9    40       9 0.5086197 4.394830e-05 1.303401 9.787224e-07 4.296958e-05
#> 10   40      10 0.5048316 4.770057e-05 1.368092 1.118360e-06 4.658221e-05
#> 11   40      11 0.5067376 4.357987e-05 1.302746 1.128395e-06 4.245148e-05
#> 12   40      12 0.5092285 4.474975e-05 1.313659 1.085366e-06 4.366439e-05
#> 13   40      13 0.5071348 4.466440e-05 1.317824 1.802947e-06 4.286146e-05
#> 14   40      14 0.5065609 4.438182e-05 1.315137 1.437899e-06 4.294393e-05
#> 15   40      15 0.5105476 5.414667e-05 1.441284 1.700695e-06 5.244597e-05
#> 16   40      16 0.5066621 4.250286e-05 1.286740 9.679414e-07 4.153492e-05
#> 17   40      17 0.5066302 4.338826e-05 1.300155 1.187226e-06 4.220104e-05
#> 18   40      18 0.5066782 4.324990e-05 1.297957 1.710916e-06 4.153898e-05
#> 19   40      19 0.5098679 4.885362e-05 1.370852 1.199788e-06 4.765383e-05
#> 20   40      20 0.5075056 4.345830e-05 1.298959 1.220742e-06 4.223756e-05
#> 21   40      21 0.5089300 4.803620e-05 1.361840 1.146971e-06 4.688923e-05
#> 22   40      22 0.5100447 4.852598e-05 1.365774 1.443809e-06 4.708217e-05
#> 23   40      23 0.5090096 4.669272e-05 1.342451 1.147783e-06 4.554494e-05
#> 24   40      24 0.5078200 4.443396e-05 1.312646 1.226818e-06 4.320714e-05
#> 25   40      25 0.5089531 4.392158e-05 1.302151 1.138012e-06 4.278357e-05
#> 26   40      26 0.5077469 4.408846e-05 1.307721 9.057981e-07 4.318266e-05
#> 27   40      27 0.5085153 4.311111e-05 1.291191 9.647838e-07 4.214633e-05
#> 28   40      28 0.5093835 4.768119e-05 1.355591 1.072679e-06 4.660851e-05
#> 29   40      29 0.5079037 4.343343e-05 1.297570 1.254241e-06 4.217919e-05
#> 30   40      30 0.5064008 4.457517e-05 1.318415 1.219988e-06 4.335518e-05
#> 31   40      31 0.5089285 4.326191e-05 1.292397 1.256456e-06 4.200545e-05
#> 32   40      32 0.5072346 4.169285e-05 1.272981 1.100225e-06 4.059263e-05
#> 33   40      33 0.5071942 4.447295e-05 1.314842 1.196551e-06 4.327639e-05
#> 34   40      34 0.5069800 4.329120e-05 1.297804 1.263449e-06 4.202775e-05
#> 35   40      35 0.5068185 4.323160e-05 1.297323 1.211783e-06 4.201982e-05
#> 36   40      36 0.5073520 4.257946e-05 1.286147 9.901428e-07 4.158932e-05
#> 37   40      37 0.5070526 4.298481e-05 1.293018 1.245079e-06 4.173973e-05
#> 38   40      38 0.5088008 5.171306e-05 1.413359 1.226221e-06 5.048684e-05
#> 39   40      39 0.5055284 4.567860e-05 1.336937 8.483101e-07 4.483029e-05
#> 40   40      40 0.5072782 4.321213e-05 1.295856 9.776568e-07 4.223447e-05
#> 41   40      41 0.5070619 4.159775e-05 1.271962 1.254144e-06 4.034361e-05
#> 42   40      42 0.5091112 4.813982e-05 1.362823 1.579680e-06 4.656014e-05
#> 43   40      43 0.5062528 4.408818e-05 1.311577 1.251974e-06 4.283620e-05
#> 44   40      44 0.5086979 4.630031e-05 1.337618 1.349559e-06 4.495075e-05
#> 45   40      45 0.5080307 4.181607e-05 1.272863 9.541513e-07 4.086192e-05
#> 46   40      46 0.5089316 4.492633e-05 1.317016 1.524714e-06 4.340161e-05
#> 47   40      47 0.5068822 4.304103e-05 1.294298 1.379409e-06 4.166162e-05
#> 48   40      48 0.5068158 4.254561e-05 1.286996 1.063237e-06 4.148237e-05
#> 49   40      49 0.5067545 4.788803e-05 1.365576 1.135581e-06 4.675245e-05
#> 50   40      50 0.5055092 4.371522e-05 1.307938 1.535098e-06 4.218012e-05
#> 51   40      51 0.5087201 4.892146e-05 1.374899 1.326472e-06 4.759499e-05
#> 52   40      52 0.5077294 4.442006e-05 1.312675 1.068876e-06 4.335118e-05
#> 53   40      53 0.5067784 4.126447e-05 1.267564 8.613582e-07 4.040312e-05
#> 54   40      54 0.5074697 4.933526e-05 1.384104 1.178953e-06 4.815631e-05
#> 55   40      55 0.5091054 4.509626e-05 1.319054 1.509509e-06 4.358675e-05
#> 56   40      56 0.5059978 4.164760e-05 1.275400 9.771647e-07 4.067043e-05
#> 57   40      57 0.5079484 4.126360e-05 1.264631 1.190694e-06 4.007290e-05
#> 58   40      58 0.5073831 4.372754e-05 1.303292 1.041339e-06 4.268620e-05
#> 59   40      59 0.5061023 4.159079e-05 1.274267 9.207427e-07 4.067005e-05
#> 60   40      60 0.5083843 4.544568e-05 1.326033 1.429830e-06 4.401585e-05
#> 61   40      61 0.5077000 4.100830e-05 1.261330 1.003516e-06 4.000478e-05
#> 62   40      62 0.5065624 4.090868e-05 1.262626 9.710313e-07 3.993765e-05
#> 63   40      63 0.5081796 4.640432e-05 1.340485 8.586216e-07 4.554570e-05
#> 64   40      64 0.5080111 4.421031e-05 1.308846 1.261368e-06 4.294895e-05
#> 65   40      65 0.5067467 4.095893e-05 1.262942 1.134012e-06 3.982491e-05
#> 66   40      66 0.5052254 4.252196e-05 1.290688 8.844551e-07 4.163750e-05
#> 67   40      67 0.5066913 4.648955e-05 1.345656 1.230351e-06 4.525920e-05
#> 68   40      68 0.5060615 4.171509e-05 1.276272 8.959441e-07 4.081915e-05
#> 69   40      69 0.5072027 4.176143e-05 1.274108 9.593352e-07 4.080210e-05
#> 70   40      70 0.5066124 4.571264e-05 1.334573 1.159747e-06 4.455289e-05
#> 71   40      71 0.5074782 4.283732e-05 1.289715 1.536322e-06 4.130099e-05
#> 72   40      72 0.5080732 4.208919e-05 1.276906 1.052136e-06 4.103705e-05
#> 73   40      73 0.5065136 4.227851e-05 1.283715 1.403750e-06 4.087476e-05
#> 74   40      74 0.5075461 4.233401e-05 1.281944 1.221618e-06 4.111239e-05
#> 75   40      75 0.5076852 4.305995e-05 1.292535 1.083922e-06 4.197603e-05
#> 76   40      76 0.5063004 4.632393e-05 1.344295 1.015092e-06 4.530884e-05
#> 77   40      77 0.5099564 4.621071e-05 1.333025 1.318175e-06 4.489254e-05
#> 78   40      78 0.5059911 4.263957e-05 1.290516 1.022360e-06 4.161720e-05
#> 79   40      79 0.5081204 5.326820e-05 1.436373 1.038604e-06 5.222960e-05
#>    corrected
#> 1      FALSE
#> 2      FALSE
#> 3      FALSE
#> 4      FALSE
#> 5      FALSE
#> 6      FALSE
#> 7      FALSE
#> 8      FALSE
#> 9      FALSE
#> 10     FALSE
#> 11     FALSE
#> 12     FALSE
#> 13     FALSE
#> 14     FALSE
#> 15     FALSE
#> 16     FALSE
#> 17     FALSE
#> 18     FALSE
#> 19     FALSE
#> 20     FALSE
#> 21     FALSE
#> 22     FALSE
#> 23     FALSE
#> 24     FALSE
#> 25     FALSE
#> 26     FALSE
#> 27     FALSE
#> 28     FALSE
#> 29     FALSE
#> 30     FALSE
#> 31     FALSE
#> 32     FALSE
#> 33     FALSE
#> 34     FALSE
#> 35     FALSE
#> 36     FALSE
#> 37     FALSE
#> 38     FALSE
#> 39     FALSE
#> 40     FALSE
#> 41     FALSE
#> 42     FALSE
#> 43     FALSE
#> 44     FALSE
#> 45     FALSE
#> 46     FALSE
#> 47     FALSE
#> 48     FALSE
#> 49     FALSE
#> 50     FALSE
#> 51     FALSE
#> 52     FALSE
#> 53     FALSE
#> 54     FALSE
#> 55     FALSE
#> 56     FALSE
#> 57     FALSE
#> 58     FALSE
#> 59     FALSE
#> 60     FALSE
#> 61     FALSE
#> 62     FALSE
#> 63     FALSE
#> 64     FALSE
#> 65     FALSE
#> 66     FALSE
#> 67     FALSE
#> 68     FALSE
#> 69     FALSE
#> 70     FALSE
#> 71     FALSE
#> 72     FALSE
#> 73     FALSE
#> 74     FALSE
#> 75     FALSE
#> 76     FALSE
#> 77     FALSE
#> 78     FALSE
#> 79     FALSE
```

### LightGBM with Hyperparameter Tuning

``` r
library(bonsai)
show_engines("boost_tree")
#> # A tibble: 10 × 2
#>    engine   mode               
#>    <chr>    <chr>              
#>  1 xgboost  classification     
#>  2 xgboost  regression         
#>  3 xgboost  quantile regression
#>  4 C5.0     classification     
#>  5 spark    classification     
#>  6 spark    regression         
#>  7 lightgbm regression         
#>  8 lightgbm classification     
#>  9 catboost regression         
#> 10 catboost classification
lgbm_model <- boost_tree(
  mtry = tune(), trees = tune(), min_n = tune(), tree_depth = tune(), learn_rate = tune(),
  engine = "lightgbm"
)
```

``` r
lgbm_proj <- ma_projection(
  formula = neet ~ sex + edu + disability,
  cluster_ids = "PSU",
  weight = "WEIGHT",
  strata = "STRATA",
  domain = c("PROV", "REGENCY"),
  working_model = lgbm_model,
  data_model = df_svy22_neet,
  data_proj = df_svy23_neet,
  cv_folds = 3,
  tuning_grid = 20,
  nest = TRUE
)

lgbm_proj$projection
```

### Projection Estimator with Random Forest Algorithm

``` r
data(df_svy_A)
data(df_svy_B)
x_predictors <- names(df_svy_A)[5:19]

# Projection RF with feature selection and bias correction
result <- projection_randomforest(
  data_model = df_svy_A,
  target_column = "Y",
  predictor_cols = x_predictors,
  data_proj = df_svy_B,
  domain1 = "province",
  domain2 = "regency",
  psu = "num",
  ssu = NULL,
  strata = NULL,
  weights = "weight",
  feature_selection = TRUE,
  bias_correction = TRUE
)
#> Info: Bias correction is enabled. Calculating indirect estimation with bias
#> correction.
#> Starting preprocessing...
#> Preprocessing completed. Starting data split...
#> Data split completed. Checking for missing values...
#> Feature selection (RFE) enabled. Starting RFE...
#> Loading required package: lattice
#> 
#> 
#> Attaching package: 'caret'
#> 
#> 
#> The following objects are masked from 'package:yardstick':
#> 
#>     precision, recall, sensitivity, specificity
#> 
#> 
#> The following object is masked from 'package:rsample':
#> 
#>     calibration
#> 
#> 
#> The following object is masked from 'package:purrr':
#> 
#>     lift
#> 
#> 
#> RFE completed. Features selected.
#> Features selected. Starting hyperparameter tuning...
#> Hyperparameter tuning completed. Training model...
#> note: only 9 unique complexity parameters in default grid. Truncating the grid to 9 .
#> Model training completed. Starting model evaluation...
#> Evaluation completed. Starting prediction on new data...
#> Prediction completed. Starting indirect estimation for domain...
#> Indirect estimation completed. Starting direct estimation...
#> Direct estimation completed. Starting bias correction estimation...
#> Bias-corrected estimation completed. Returning results...
print(result)
#> $model
#> Random Forest 
#> 
#> 1600 samples
#>   10 predictor
#>    2 classes: 'No', 'Yes' 
#> 
#> No pre-processing
#> Resampling: Cross-Validated (5 fold) 
#> Summary of sample sizes: 1280, 1281, 1279, 1280, 1280 
#> Addtional sampling using SMOTE
#> 
#> Resampling results across tuning parameters:
#> 
#>   mtry  splitrule   Accuracy   Kappa    
#>    2    gini        0.8931167  0.7620187
#>    2    extratrees  0.8837592  0.7420187
#>    3    gini        0.8931167  0.7621940
#>    3    extratrees  0.8887476  0.7535799
#>    4    gini        0.8924957  0.7609485
#>    4    extratrees  0.8912476  0.7581370
#>    5    gini        0.8918707  0.7596592
#>    5    extratrees  0.8906207  0.7571926
#>    6    gini        0.8899937  0.7555621
#>    6    extratrees  0.8912476  0.7583131
#>    7    gini        0.8893706  0.7538906
#>    7    extratrees  0.8937496  0.7640757
#>    8    gini        0.8862437  0.7470623
#>    8    extratrees  0.8893667  0.7543874
#>    9    gini        0.8837495  0.7419740
#>    9    extratrees  0.8893687  0.7544111
#>   10    gini        0.8868706  0.7481384
#>   10    extratrees  0.8893667  0.7545592
#> 
#> Tuning parameter 'min.node.size' was held constant at a value of 1
#> Accuracy was used to select the optimal model using the largest value.
#> The final values used for the model were mtry = 7, splitrule = extratrees
#>  and min.node.size = 1.
#> 
#> $importance
#> ranger variable importance
#> 
#>     Overall
#> x10 100.000
#> x4   35.308
#> x6   31.589
#> x2   14.970
#> x1   12.545
#> x8   11.199
#> x5    6.711
#> x14   3.949
#> x15   0.622
#> x7    0.000
#> 
#> $train_accuracy
#> Accuracy 
#>        1 
#> 
#> $validation_accuracy
#> Accuracy 
#>   0.9025 
#> 
#> $validation_performance
#> Confusion Matrix and Statistics
#> 
#>           Reference
#> Prediction  No Yes
#>        No  119  14
#>        Yes  25 242
#>                                           
#>                Accuracy : 0.9025          
#>                  95% CI : (0.8691, 0.9297)
#>     No Information Rate : 0.64            
#>     P-Value [Acc > NIR] : <2e-16          
#>                                           
#>                   Kappa : 0.7848          
#>                                           
#>  Mcnemar's Test P-Value : 0.1093          
#>                                           
#>             Sensitivity : 0.8264          
#>             Specificity : 0.9453          
#>          Pos Pred Value : 0.8947          
#>          Neg Pred Value : 0.9064          
#>              Prevalence : 0.3600          
#>          Detection Rate : 0.2975          
#>    Detection Prevalence : 0.3325          
#>       Balanced Accuracy : 0.8859          
#>                                           
#>        'Positive' Class : No              
#>                                           
#> 
#> $data_proj
#> # A tibble: 8,000 × 21
#>    province regency id_ind   num weight    x1    x2    x3    x4    x5    x6
#>       <dbl>   <dbl>  <dbl> <dbl>  <dbl> <dbl> <dbl> <dbl> <dbl> <dbl> <dbl>
#>  1       31      19  18362     1      5     0     2     1    70     3     9
#>  2       31      25  24661     2      5     1     2     1    35     4     1
#>  3       31      30  29630     3      5     0     2     0    57     5     6
#>  4       31      18  17536     4      5     1     1     0    49     2     3
#>  5       31       2   1967     5      5     1     2     0    45     5     4
#>  6       31      14  13395     6      5     1     1     1    42     1     5
#>  7       31       5   4673     7      5     0     2     1    19     4     9
#>  8       31      27  26950     8      5     0     2     0    39     4    10
#>  9       31       5   4701     9      5     1     1     1    40     3     1
#> 10       31      22  21696    10      5     0     1     1    64     2     4
#> # ℹ 7,990 more rows
#> # ℹ 10 more variables: x7 <dbl>, x8 <dbl>, x9 <dbl>, x10 <dbl>, x11 <dbl>,
#> #   x12 <dbl>, x13 <dbl>, x14 <dbl>, x15 <dbl>, Est_Y <fct>
#> 
#> $Direct
#>    Estimation_Direct Variance  RSE
#> 31                64 0.000115 1.68
#> 
#> $Domain1_corrected_bias
#>    Estimation_Domain1 Variance  RSE Est_corrected Var_corrected RSE_corrected
#> 31              67.89  2.7e-05 0.77         67.34       3.3e-05          0.85
#> 
#> $Domain2_corrected_bias
#>       Estimation_Domain2 Variance  RSE Est_corrected Var_corrected
#> 31.1               65.76 0.001224 5.32         65.21      0.001453
#> 31.2               70.78 0.000945 4.34         70.23      0.001174
#> 31.3               68.61 0.000966 4.53         68.06      0.001195
#> 31.4               63.33 0.001106 5.25         62.78      0.001335
#> 31.5               61.58 0.001245 5.73         61.03      0.001474
#> 31.6               73.33 0.001087 4.49         72.78      0.001316
#> 31.7               64.59 0.001094 5.12         64.04      0.001323
#> 31.8               68.35 0.000992 4.61         67.80      0.001221
#> 31.9               57.36 0.001242 6.14         56.81      0.001471
#> 31.10              76.85 0.000824 3.73         76.30      0.001053
#> 31.11              70.72 0.001144 4.78         70.17      0.001373
#> 31.12              66.96 0.000975 4.66         66.41      0.001204
#> 31.13              66.67 0.001158 5.10         66.12      0.001387
#> 31.14              62.80 0.001129 5.35         62.25      0.001358
#> 31.15              63.77 0.001116 5.24         63.22      0.001345
#> 31.16              70.41 0.001233 4.99         69.86      0.001462
#> 31.17              65.32 0.001310 5.54         64.77      0.001539
#> 31.18              68.04 0.001121 4.92         67.49      0.001350
#> 31.19              71.65 0.001047 4.52         71.10      0.001276
#> 31.20              66.67 0.001058 4.88         66.12      0.001287
#> 31.21              76.56 0.000935 3.99         76.01      0.001164
#> 31.22              64.79 0.001071 5.05         64.24      0.001300
#> 31.23              72.55 0.000976 4.31         72.00      0.001205
#> 31.24              62.94 0.001184 5.47         62.39      0.001413
#> 31.25              74.09 0.000995 4.26         73.54      0.001224
#> 31.26              69.67 0.001002 4.54         69.12      0.001231
#> 31.27              67.45 0.001036 4.77         66.90      0.001265
#> 31.28              66.50 0.001098 4.98         65.95      0.001327
#> 31.29              69.61 0.001037 4.63         69.06      0.001266
#> 31.30              65.98 0.001157 5.16         65.43      0.001386
#> 31.31              61.84 0.001140 5.46         61.29      0.001369
#> 31.32              70.05 0.001065 4.66         69.50      0.001294
#> 31.33              69.35 0.001143 4.87         68.80      0.001372
#> 31.34              69.27 0.001039 4.65         68.72      0.001268
#> 31.35              68.11 0.001174 5.03         67.56      0.001403
#> 31.36              68.78 0.001048 4.71         68.23      0.001277
#> 31.37              67.50 0.001097 4.91         66.95      0.001326
#> 31.38              70.56 0.001055 4.60         70.01      0.001284
#> 31.39              69.86 0.001008 4.54         69.31      0.001237
#> 31.40              67.20 0.001185 5.12         66.65      0.001414
#>       RSE_corrected
#> 31.1           5.85
#> 31.2           4.88
#> 31.3           5.08
#> 31.4           5.82
#> 31.5           6.29
#> 31.6           4.98
#> 31.7           5.68
#> 31.8           5.15
#> 31.9           6.75
#> 31.10          4.25
#> 31.11          5.28
#> 31.12          5.22
#> 31.13          5.63
#> 31.14          5.92
#> 31.15          5.80
#> 31.16          5.47
#> 31.17          6.06
#> 31.18          5.44
#> 31.19          5.02
#> 31.20          5.43
#> 31.21          4.49
#> 31.22          5.61
#> 31.23          4.82
#> 31.24          6.02
#> 31.25          4.76
#> 31.26          5.08
#> 31.27          5.32
#> 31.28          5.52
#> 31.29          5.15
#> 31.30          5.69
#> 31.31          6.04
#> 31.32          5.18
#> 31.33          5.38
#> 31.34          5.18
#> 31.35          5.54
#> 31.36          5.24
#> 31.37          5.44
#> 31.38          5.12
#> 31.39          5.07
#> 31.40          5.64
```

## Reference

Kim, J. K., & Rao, J. N. K. (2012). Combining data from two independent
surveys: a model-assisted approach. *Biometrika*, 99(1), 85-100.
<https://doi.org/10.1093/biomet/asr063>
