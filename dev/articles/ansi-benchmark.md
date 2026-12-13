# ANSI function benchmarks

\$output function (x, options) { if (class == “output” && output_asis(x,
options)) return(x) hook.t(x, options\[\[paste0(“attr.”, class)\]\],
options\[\[paste0(“class.”, class)\]\]) } \<bytecode: 0x58db17fd4af8\>
\<environment: 0x58db18a6ad28\>

## Introduction

Often we can use the corresponding base R function as a baseline. We
also compare to the fansi package, where it is possible.

## Data

In cli the typical use case is short string scalars, but we run some
benchmarks longer strings and string vectors as well.

``` r

library(cli)
library(fansi)
options(cli.unicode = TRUE)
options(cli.num_colors = 256)
```

``` r

ansi <- format_inline(
  "{col_green(symbol$tick)} {.code print(x)} {.emph emphasised}"
)
```

``` r

plain <- ansi_strip(ansi)
```

``` r

vec_plain <- rep(plain, 100)
vec_ansi <- rep(ansi, 100)
vec_plain6 <- rep(plain, 6)
vec_ansi6 <- rep(plain, 6)
```

``` r

txt_plain <- paste(vec_plain, collapse = " ")
txt_ansi <- paste(vec_ansi, collapse = " ")
```

``` r

uni <- paste(
  "\U0001f477\u200d\u2640\ufe0f",
  "\U0001f477\U0001f3fb",
  "\U0001f477\u200d\u2640\ufe0f",
  "\U0001f477\U0001f3fb",
  "\U0001f477\U0001f3ff\u200d\u2640\ufe0f"
)
vec_uni <- rep(uni, 100)
txt_uni <- paste(vec_uni, collapse = " ")
```

## ANSI functions

### `ansi_align()`

``` r

bench::mark(
  ansi  = ansi_align(ansi, width = 20),
  plain = ansi_align(plain, width = 20), 
  base  = format(plain, width = 20),
  check = FALSE
)
```

``` fansi
#> # A tibble: 3 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 ansi        21.63µs  24.77µs    39339.    99.6KB     43.3
#> 2 plain        21.8µs  24.69µs    39279.        0B     43.3
#> 3 base         6.15µs   7.31µs   131350.    48.6KB     39.4
```

``` r

bench::mark(
  ansi  = ansi_align(ansi, width = 20, align = "right"),
  plain = ansi_align(plain, width = 20, align = "right"), 
  base  = format(plain, width = 20, justify = "right"),
  check = FALSE
)
```

``` fansi
#> # A tibble: 3 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 ansi        22.32µs  26.12µs    37154.        0B     44.6
#> 2 plain        22.1µs  25.87µs    37446.        0B     45.0
#> 3 base         6.97µs   8.36µs   115503.        0B     46.2
```

### `ansi_chartr()`

``` r

bench::mark(
  ansi  = ansi_chartr("abc", "XYZ", ansi),
  plain = ansi_chartr("abc", "XYZ", plain),
  base  = chartr("abc", "XYZ", plain),
  check = FALSE
)
```

``` fansi
#> # A tibble: 3 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 ansi           54µs  61.42µs    15842.   77.03KB     32.7
#> 2 plain        41.8µs  47.55µs    20435.    8.91KB     32.5
#> 3 base            1µs   1.07µs   856574.        0B      0
```

### `ansi_columns()`

``` r

bench::mark(
  ansi  = ansi_columns(vec_ansi6, width = 120),
  plain = ansi_columns(vec_plain6, width = 120),
  check = FALSE
)
```

``` fansi
#> # A tibble: 2 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 ansi          153µs    173µs     5573.   33.23KB     36.8
#> 2 plain         151µs    162µs     6067.    1.09KB     23.3
```

### `ansi_has_any()`

``` r

bench::mark(
  cli_ansi        = ansi_has_any(ansi),
  fansi_ansi      = has_sgr(ansi),
  cli_plain       = ansi_has_any(plain),
  fansi_plain     = has_sgr(plain),
  cli_vec_ansi    = ansi_has_any(vec_ansi),
  fansi_vec_ansi  = has_sgr(vec_ansi),
  cli_vec_plain   = ansi_has_any(vec_plain),
  fansi_vec_plain = has_sgr(vec_plain),
  cli_txt_ansi    = ansi_has_any(txt_ansi),
  fansi_txt_ansi  = has_sgr(txt_ansi),
  cli_txt_plain   = ansi_has_any(txt_plain),
  fansi_txt_plain = has_sgr(vec_plain),
  check = FALSE
)
```

``` fansi
#> # A tibble: 12 × 6
#>    expression           min   median `itr/sec` mem_alloc `gc/sec`
#>    <bch:expr>      <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#>  1 cli_ansi          3.15µs   3.67µs   260721.    9.27KB     26.1
#>  2 fansi_ansi       15.94µs     18µs    53873.    4.18KB     21.6
#>  3 cli_plain         3.23µs   3.71µs   261838.        0B     26.2
#>  4 fansi_plain      15.76µs  18.39µs    43243.      688B     17.3
#>  5 cli_vec_ansi      3.95µs    4.7µs   206911.      448B     20.7
#>  6 fansi_vec_ansi   21.14µs  23.95µs    40679.    5.02KB     20.3
#>  7 cli_vec_plain     4.34µs   4.95µs   198096.      448B      0  
#>  8 fansi_vec_plain  20.21µs  22.51µs    43227.    5.02KB     21.6
#>  9 cli_txt_ansi      3.17µs   3.67µs   265780.        0B     26.6
#> 10 fansi_txt_ansi   15.83µs  17.76µs    54766.      688B     21.9
#> 11 cli_txt_plain     3.84µs   4.35µs   221813.        0B     22.2
#> 12 fansi_txt_plain  20.52µs  22.71µs    42833.    5.02KB     17.1
```

### `ansi_html()`

This is typically used with longer text.

``` r

bench::mark(
  cli   = ansi_html(txt_ansi),
  fansi = sgr_to_html(txt_ansi, classes = TRUE),
  check = FALSE
)
```

``` fansi
#> # A tibble: 2 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 cli          31.3µs   32.9µs    29967.    22.7KB     5.99
#> 2 fansi        58.4µs     62µs    15787.    55.3KB    10.3
```

### `ansi_nchar()`

``` r

bench::mark(
  cli_ansi        = ansi_nchar(ansi),
  fansi_ansi      = nchar_sgr(ansi),
  base_ansi       = nchar(ansi),
  cli_plain       = ansi_nchar(plain),
  fansi_plain     = nchar_sgr(plain),
  base_plain      = nchar(plain),
  cli_vec_ansi    = ansi_nchar(vec_ansi),
  fansi_vec_ansi  = nchar_sgr(vec_ansi),
  base_vec_ansi   = nchar(vec_ansi),
  cli_vec_plain   = ansi_nchar(vec_plain),
  fansi_vec_plain = nchar_sgr(vec_plain),
  base_vec_plain  = nchar(vec_plain),
  cli_txt_ansi    = ansi_nchar(txt_ansi),
  fansi_txt_ansi  = nchar_sgr(txt_ansi),
  base_txt_ansi   = nchar(txt_ansi),
  cli_txt_plain   = ansi_nchar(txt_plain),
  fansi_txt_plain = nchar_sgr(txt_plain),
  base_txt_plain  = nchar(txt_plain),
  check = FALSE
)
```

``` fansi
#> # A tibble: 18 × 6
#>    expression           min   median `itr/sec` mem_alloc `gc/sec`
#>    <bch:expr>      <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#>  1 cli_ansi          3.54µs    4.1µs   237381.        0B    23.7 
#>  2 fansi_ansi        38.6µs  42.53µs    22987.   38.84KB    18.4 
#>  3 base_ansi       550.99ns 601.05ns  1498579.        0B   150.  
#>  4 cli_plain         3.63µs   4.24µs   229748.        0B    23.0 
#>  5 fansi_plain      38.65µs  42.82µs    22820.      688B    18.3 
#>  6 base_plain      501.05ns 551.11ns  1650269.        0B     0   
#>  7 cli_vec_ansi     14.63µs  15.49µs    63652.      448B     6.37
#>  8 fansi_vec_ansi   50.44µs  54.05µs    18108.    5.02KB    16.9 
#>  9 base_vec_ansi     8.27µs   9.44µs   104618.      448B     0   
#> 10 cli_vec_plain    14.55µs  15.55µs    63506.      448B     6.35
#> 11 fansi_vec_plain  45.24µs  48.88µs    19995.    5.02KB    16.9 
#> 12 base_vec_plain    5.06µs   6.04µs   167065.      448B     0   
#> 13 cli_txt_ansi     15.11µs  15.95µs    61727.        0B     6.17
#> 14 fansi_txt_ansi   45.59µs  50.16µs    19530.      688B    16.7 
#> 15 base_txt_ansi     7.84µs  10.23µs    97902.        0B     0   
#> 16 cli_txt_plain    14.48µs  15.24µs    64604.        0B     6.46
#> 17 fansi_txt_plain   40.2µs  44.47µs    21966.      688B    19.8 
#> 18 base_txt_plain     4.7µs   5.56µs   180534.        0B     0
```

``` r

bench::mark(
  cli_ansi        = ansi_nchar(ansi, type = "width"),
  fansi_ansi      = nchar_sgr(ansi, type = "width"),
  base_ansi       = nchar(ansi, "width"),
  cli_plain       = ansi_nchar(plain, type = "width"),
  fansi_plain     = nchar_sgr(plain, type = "width"),
  base_plain      = nchar(plain, "width"),
  cli_vec_ansi    = ansi_nchar(vec_ansi, type = "width"),
  fansi_vec_ansi  = nchar_sgr(vec_ansi, type = "width"),
  base_vec_ansi   = nchar(vec_ansi, "width"),
  cli_vec_plain   = ansi_nchar(vec_plain, type = "width"),
  fansi_vec_plain = nchar_sgr(vec_plain, type = "width"),
  base_vec_plain  = nchar(vec_plain, "width"),
  cli_txt_ansi    = ansi_nchar(txt_ansi, type = "width"),
  fansi_txt_ansi  = nchar_sgr(txt_ansi, type = "width"),
  base_txt_ansi   = nchar(txt_ansi, "width"),
  cli_txt_plain   = ansi_nchar(txt_plain, type = "width"),
  fansi_txt_plain = nchar_sgr(txt_plain, type = "width"),
  base_txt_plain  = nchar(txt_plain, type = "width"),
  check = FALSE
)
```

``` fansi
#> # A tibble: 18 × 6
#>    expression           min   median `itr/sec` mem_alloc `gc/sec`
#>    <bch:expr>      <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#>  1 cli_ansi          4.43µs   5.21µs   186510.        0B    18.7 
#>  2 fansi_ansi       39.76µs  43.22µs    22624.      688B    20.4 
#>  3 base_ansi       791.04ns 872.07ns  1067068.        0B     0   
#>  4 cli_plain         4.47µs   5.16µs   187492.        0B    18.8 
#>  5 fansi_plain      38.74µs  42.57µs    22969.      688B    20.2 
#>  6 base_plain      631.09ns 701.05ns  1311454.        0B     0   
#>  7 cli_vec_ansi     18.06µs  19.38µs    50940.      448B     5.09
#>  8 fansi_vec_ansi   50.24µs  54.75µs    17726.    5.02KB    16.9 
#>  9 base_vec_ansi    24.78µs  26.74µs    37008.      448B     0   
#> 10 cli_vec_plain    17.69µs  18.58µs    52983.      448B     5.30
#> 11 fansi_vec_plain  45.08µs  48.88µs    20008.    5.02KB    16.9 
#> 12 base_vec_plain   13.63µs  14.45µs    68580.      448B     0   
#> 13 cli_txt_ansi     18.72µs  20.15µs    48968.        0B     4.90
#> 14 fansi_txt_ansi   45.88µs  50.49µs    19409.      688B    16.8 
#> 15 base_txt_ansi     27.3µs  28.92µs    34148.        0B     3.42
#> 16 cli_txt_plain     18.3µs  19.17µs    51412.        0B     5.14
#> 17 fansi_txt_plain  40.81µs  44.33µs    22015.      688B    17.6 
#> 18 base_txt_plain   14.97µs  15.51µs    63801.        0B     0
```

### `ansi_simplify()`

Nothing to compare here.

``` r

bench::mark(
  cli_ansi      = ansi_simplify(ansi),
  cli_plain     = ansi_simplify(plain),
  cli_vec_ansi  = ansi_simplify(vec_ansi),
  cli_vec_plain = ansi_simplify(vec_plain),
  cli_txt_ansi  = ansi_simplify(txt_ansi),
  cli_txt_plain = ansi_simplify(txt_plain),
  check = FALSE
)
```

``` fansi
#> # A tibble: 6 × 6
#>   expression         min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr>    <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 cli_ansi        3.44µs   3.97µs   245160.        0B    24.5 
#> 2 cli_plain       3.31µs   3.95µs   247760.        0B     0   
#> 3 cli_vec_ansi   17.18µs  18.06µs    54590.      848B     5.46
#> 4 cli_vec_plain    5.4µs   6.08µs   160584.      848B    16.1 
#> 5 cli_txt_ansi   17.02µs  18.09µs    53941.        0B     5.39
#> 6 cli_txt_plain   4.05µs   4.67µs   208726.        0B    20.9
```

### `ansi_strip()`

``` r

bench::mark(
  cli_ansi        = ansi_strip(ansi),
  fansi_ansi      = strip_sgr(ansi),
  cli_plain       = ansi_strip(plain),
  fansi_plain     = strip_sgr(plain),
  cli_vec_ansi    = ansi_strip(vec_ansi),
  fansi_vec_ansi  = strip_sgr(vec_ansi),
  cli_vec_plain   = ansi_strip(vec_plain),
  fansi_vec_plain = strip_sgr(vec_plain),
  cli_txt_ansi    = ansi_strip(txt_ansi),
  fansi_txt_ansi  = strip_sgr(txt_ansi),
  cli_txt_plain   = ansi_strip(txt_plain),
  fansi_txt_plain = strip_sgr(txt_plain),
  check = FALSE
)
```

``` fansi
#> # A tibble: 12 × 6
#>    expression           min   median `itr/sec` mem_alloc `gc/sec`
#>    <bch:expr>      <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#>  1 cli_ansi          13.9µs   15.5µs    62682.        0B     25.1
#>  2 fansi_ansi        14.4µs   16.1µs    60472.    7.24KB     24.2
#>  3 cli_plain         13.7µs   15.1µs    64311.        0B     32.2
#>  4 fansi_plain         14µs   15.9µs    61285.      688B     24.5
#>  5 cli_vec_ansi      18.6µs   20.7µs    46892.      848B     18.8
#>  6 fansi_vec_ansi    27.5µs   29.7µs    32892.    5.41KB     13.2
#>  7 cli_vec_plain       15µs   16.7µs    58445.      848B     23.4
#>  8 fansi_vec_plain   19.8µs   21.8µs    44840.    4.59KB     17.9
#>  9 cli_txt_ansi      18.3µs   20.3µs    48008.        0B     19.2
#> 10 fansi_txt_ansi    22.8µs   24.9µs    39285.    5.12KB     19.7
#> 11 cli_txt_plain     14.3µs     16µs    60995.        0B     24.4
#> 12 fansi_txt_plain   14.9µs   16.8µs    57969.      688B     23.2
```

### `ansi_strsplit()`

``` r

bench::mark(
  cli_ansi        = ansi_strsplit(ansi, "i"),
  fansi_ansi      = strsplit_sgr(ansi, "i"),
  base_ansi       = strsplit(ansi, "i"),
  cli_plain       = ansi_strsplit(plain, "i"),
  fansi_plain     = strsplit_sgr(plain, "i"),
  base_plain      = strsplit(plain, "i"),
  cli_vec_ansi    = ansi_strsplit(vec_ansi, "i"),
  fansi_vec_ansi  = strsplit_sgr(vec_ansi, "i"),
  base_vec_ansi   = strsplit(vec_ansi, "i"),
  cli_vec_plain   = ansi_strsplit(vec_plain, "i"),
  fansi_vec_plain = strsplit_sgr(vec_plain, "i"),
  base_vec_plain  = strsplit(vec_plain, "i"),
  cli_txt_ansi    = ansi_strsplit(txt_ansi, "i"),
  fansi_txt_ansi  = strsplit_sgr(txt_ansi, "i"),
  base_txt_ansi   = strsplit(txt_ansi, "i"),
  cli_txt_plain   = ansi_strsplit(txt_plain, "i"),
  fansi_txt_plain = strsplit_sgr(txt_plain, "i"),
  base_txt_plain  = strsplit(txt_plain, "i"),
  check = FALSE
)
```

``` fansi
#> # A tibble: 18 × 6
#>    expression           min   median `itr/sec` mem_alloc `gc/sec`
#>    <bch:expr>      <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#>  1 cli_ansi         68.14µs  73.31µs    13262.  104.86KB    23.5 
#>  2 fansi_ansi       58.95µs  65.08µs    15017.  106.35KB    21.3 
#>  3 base_ansi         2.13µs   2.32µs   414440.      224B     0   
#>  4 cli_plain        67.05µs  72.92µs    13380.    8.09KB    25.6 
#>  5 fansi_plain      59.17µs  64.51µs    14990.    9.62KB    21.3 
#>  6 base_plain        1.88µs   2.02µs   476226.        0B     0   
#>  7 cli_vec_ansi      3.84ms   4.03ms      247.  823.77KB    23.1 
#>  8 fansi_vec_ansi   588.9µs 639.23µs     1541.  846.81KB    27.6 
#>  9 base_vec_ansi    77.19µs  81.76µs    11920.    22.7KB     6.32
#> 10 cli_vec_plain     3.74ms      4ms      246.  823.77KB    23.6 
#> 11 fansi_vec_plain  554.9µs 608.29µs     1583.  845.98KB    27.6 
#> 12 base_vec_plain   53.18µs  57.94µs    16939.      848B     6.13
#> 13 cli_txt_ansi      1.78ms   1.84ms      539.    63.6KB     2.02
#> 14 fansi_txt_ansi  800.22µs 830.74µs     1159.   35.05KB     0   
#> 15 base_txt_ansi    76.27µs  80.71µs    12199.   18.47KB     4.17
#> 16 cli_txt_plain     1.34ms    1.4ms      702.    63.6KB     2.02
#> 17 fansi_txt_plain 262.72µs  279.5µs     3541.    30.6KB     4.07
#> 18 base_txt_plain   44.82µs  48.09µs    20462.   11.05KB     4.09
```

### `ansi_strtrim()`

``` r

bench::mark(
  cli_ansi        = ansi_strtrim(ansi, 10),
  fansi_ansi      = strtrim_sgr(ansi, 10),
  base_ansi       = strtrim(ansi, 10),
  cli_plain       = ansi_strtrim(plain, 10),
  fansi_plain     = strtrim_sgr(plain, 10),
  base_plain      = strtrim(plain, 10),
  cli_vec_ansi    = ansi_strtrim(vec_ansi, 10),
  fansi_vec_ansi  = strtrim_sgr(vec_ansi, 10),
  base_vec_ansi   = strtrim(vec_ansi, 10),
  cli_vec_plain   = ansi_strtrim(vec_plain, 10),
  fansi_vec_plain = strtrim_sgr(vec_plain, 10),
  base_vec_plain  = strtrim(vec_plain, 10),
  cli_txt_ansi    = ansi_strtrim(txt_ansi, 10),
  fansi_txt_ansi  = strtrim_sgr(txt_ansi, 10),
  base_txt_ansi   = strtrim(txt_ansi, 10),
  cli_txt_plain   = ansi_strtrim(txt_plain, 10),
  fansi_txt_plain = strtrim_sgr(txt_plain, 10),
  base_txt_plain  = strtrim(txt_plain, 10),
  check = FALSE
)
```

``` fansi
#> # A tibble: 18 × 6
#>    expression           min   median `itr/sec` mem_alloc `gc/sec`
#>    <bch:expr>      <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#>  1 cli_ansi          77.6µs   86.7µs    10487.   33.84KB     21.2
#>  2 fansi_ansi        28.2µs   32.6µs    29072.   31.42KB     20.4
#>  3 base_ansi        631.1ns  701.1ns  1346667.     4.2KB      0  
#>  4 cli_plain         76.1µs   83.9µs    11483.        0B     21.0
#>  5 fansi_plain         29µs   32.5µs    29234.      872B     20.5
#>  6 base_plain       580.1ns    651ns  1436998.        0B      0  
#>  7 cli_vec_ansi     140.5µs  153.5µs     6382.   16.73KB     12.7
#>  8 fansi_vec_ansi    63.8µs   69.1µs    13998.    5.59KB     12.6
#>  9 base_vec_ansi     19.7µs   20.5µs    48261.      848B      0  
#> 10 cli_vec_plain    118.7µs  129.4µs     7536.   16.73KB     14.8
#> 11 fansi_vec_plain   58.8µs   63.5µs    15225.    5.59KB     12.7
#> 12 base_vec_plain      17µs   17.7µs    56005.      848B      0  
#> 13 cli_txt_ansi      79.5µs   85.5µs    11454.        0B     21.0
#> 14 fansi_txt_ansi    28.2µs     31µs    31007.      872B     21.7
#> 15 base_txt_ansi    631.1ns    691ns  1327531.        0B      0  
#> 16 cli_txt_plain     75.3µs     81µs    12024.        0B     23.4
#> 17 fansi_txt_plain   28.1µs   31.2µs    27712.      872B     19.4
#> 18 base_txt_plain   590.1ns  631.1ns  1456492.        0B      0
```

### `ansi_strwrap()`

This function is most useful for longer text, but it is often called for
short text in cli, so it makes sense to benchmark that as well.

``` r

bench::mark(
  cli_ansi        = ansi_strwrap(ansi, 30),
  fansi_ansi      = strwrap_sgr(ansi, 30),
  base_ansi       = strwrap(ansi, 30),
  cli_plain       = ansi_strwrap(plain, 30),
  fansi_plain     = strwrap_sgr(plain, 30),
  base_plain      = strwrap(plain, 30),
  cli_vec_ansi    = ansi_strwrap(vec_ansi, 30),
  fansi_vec_ansi  = strwrap_sgr(vec_ansi, 30),
  base_vec_ansi   = strwrap(vec_ansi, 30),
  cli_vec_plain   = ansi_strwrap(vec_plain, 30),
  fansi_vec_plain = strwrap_sgr(vec_plain, 30),
  base_vec_plain  = strwrap(vec_plain, 30),
  cli_txt_ansi    = ansi_strwrap(txt_ansi, 30),
  fansi_txt_ansi  = strwrap_sgr(txt_ansi, 30),
  base_txt_ansi   = strwrap(txt_ansi, 30),
  cli_txt_plain   = ansi_strwrap(txt_plain, 30),
  fansi_txt_plain = strwrap_sgr(txt_plain, 30),
  base_txt_plain  = strwrap(txt_plain, 30),
  check = FALSE
)
```

``` fansi
#> # A tibble: 18 × 6
#>    expression           min   median `itr/sec` mem_alloc `gc/sec`
#>    <bch:expr>      <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#>  1 cli_ansi        207.97µs 221.63µs    4399.     6.18KB    21.2 
#>  2 fansi_ansi       51.45µs  57.39µs   16944.    97.33KB    18.9 
#>  3 base_ansi        18.37µs  20.23µs   47716.         0B    19.1 
#>  4 cli_plain       127.16µs 137.81µs    7050.         0B    23.4 
#>  5 fansi_plain       49.8µs  55.49µs   17615.       872B    18.9 
#>  6 base_plain       14.76µs  16.57µs   58539.         0B    23.4 
#>  7 cli_vec_ansi     21.48ms  22.09ms      45.2   94.67KB    45.2 
#>  8 fansi_vec_ansi  125.45µs 133.78µs    7353.     7.25KB    10.4 
#>  9 base_vec_ansi     1.23ms   1.33ms     750.    48.18KB    22.1 
#> 10 cli_vec_plain    13.59ms  14.19ms      70.9    2.48KB    29.5 
#> 11 fansi_vec_plain  99.53µs 108.06µs    8992.     6.42KB    12.6 
#> 12 base_vec_plain  913.91µs 952.75µs    1043.     47.4KB    21.6 
#> 13 cli_txt_ansi     13.58ms  13.91ms      71.3    4.27MB    11.9 
#> 14 fansi_txt_ansi  121.45µs 130.57µs    6876.     6.77KB     8.21
#> 15 base_txt_ansi   732.05µs 779.08µs    1257.   582.06KB    16.1 
#> 16 cli_txt_plain   710.97µs 759.66µs    1293.   369.84KB    15.8 
#> 17 fansi_txt_plain  95.81µs 103.36µs    9530.     2.51KB    12.5 
#> 18 base_txt_plain  494.13µs 536.63µs    1813.   367.31KB    16.0
```

### `ansi_substr()`

``` r

bench::mark(
  cli_ansi        = ansi_substr(ansi, 2, 10),
  fansi_ansi      = substr_sgr(ansi, 2, 10),
  base_ansi       = substr(ansi, 2, 10),
  cli_plain       = ansi_substr(plain, 2, 10),
  fansi_plain     = substr_sgr(plain, 2, 10),
  base_plain      = substr(plain, 2, 10),
  cli_vec_ansi    = ansi_substr(vec_ansi, 2, 10),
  fansi_vec_ansi  = substr_sgr(vec_ansi, 2, 10),
  base_vec_ansi   = substr(vec_ansi, 2, 10),
  cli_vec_plain   = ansi_substr(vec_plain, 2, 10),
  fansi_vec_plain = substr_sgr(vec_plain, 2, 10),
  base_vec_plain  = substr(vec_plain, 2, 10),
  cli_txt_ansi    = ansi_substr(txt_ansi, 2, 10),
  fansi_txt_ansi  = substr_sgr(txt_ansi, 2, 10),
  base_txt_ansi   = substr(txt_ansi, 2, 10),
  cli_txt_plain   = ansi_substr(txt_plain, 2, 10),
  fansi_txt_plain = substr_sgr(txt_plain, 2, 10),
  base_txt_plain  = substr(txt_plain, 2, 10),
  check = FALSE
)
```

``` fansi
#> # A tibble: 18 × 6
#>    expression           min   median `itr/sec` mem_alloc `gc/sec`
#>    <bch:expr>      <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#>  1 cli_ansi          3.77µs   4.45µs   213930.   25.09KB    21.4 
#>  2 fansi_ansi       42.38µs  47.98µs    18735.   28.48KB    19.1 
#>  3 base_ansi        641.1ns 691.16ns  1260241.        0B     0   
#>  4 cli_plain         3.75µs   4.57µs   210765.        0B    21.1 
#>  5 fansi_plain       42.1µs  47.48µs    20600.    1.98KB    19.3 
#>  6 base_plain      631.09ns 672.07ns  1348196.        0B     0   
#>  7 cli_vec_ansi     15.03µs  16.04µs    61268.     1.7KB     6.13
#>  8 fansi_vec_ansi    60.9µs  66.84µs    14656.    8.86KB    15.0 
#>  9 base_vec_ansi     3.58µs   3.98µs   246765.      848B     0   
#> 10 cli_vec_plain    13.54µs  14.56µs    67395.     1.7KB     6.74
#> 11 fansi_vec_plain  58.39µs  64.57µs    15130.    8.86KB    15.0 
#> 12 base_vec_plain    3.62µs   3.88µs   250488.      848B     0   
#> 13 cli_txt_ansi      3.77µs   4.45µs   216786.        0B    21.7 
#> 14 fansi_txt_ansi   42.17µs  47.61µs    20532.    1.98KB    19.1 
#> 15 base_txt_ansi     2.32µs   2.72µs   371536.        0B     0   
#> 16 cli_txt_plain     4.35µs    5.1µs   189597.        0B    19.0 
#> 17 fansi_txt_plain  42.59µs  48.01µs    20298.    1.98KB    19.1 
#> 18 base_txt_plain     1.6µs   1.83µs   517113.        0B    51.7
```

### `ansi_tolower()` , `ansi_toupper()`

``` r

bench::mark(
  cli_ansi        = ansi_tolower(ansi),
  base_ansi       = tolower(ansi),
  cli_plain       = ansi_tolower(plain),
  base_plain      = tolower(plain),
  cli_vec_ansi    = ansi_tolower(vec_ansi),
  base_vec_ansi   = tolower(vec_ansi),
  cli_vec_plain   = ansi_tolower(vec_plain),
  base_vec_plain  = tolower(vec_plain),
  cli_txt_ansi    = ansi_tolower(txt_ansi),
  base_txt_ansi   = tolower(txt_ansi),
  cli_txt_plain   = ansi_tolower(txt_plain),
  base_txt_plain  = tolower(txt_plain),
  check = FALSE
)
```

``` fansi
#> # A tibble: 12 × 6
#>    expression          min   median `itr/sec` mem_alloc `gc/sec`
#>    <bch:expr>     <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#>  1 cli_ansi        52.39µs  57.48µs    16842.    12.1KB    16.9 
#>  2 base_ansi      821.08ns 912.11ns  1053359.        0B     0   
#>  3 cli_plain       41.61µs  46.02µs    21196.    8.91KB    14.8 
#>  4 base_plain     611.06ns 671.02ns  1428803.        0B     0   
#>  5 cli_vec_ansi     2.51ms   2.67ms      374.  838.95KB    22.2 
#>  6 base_vec_ansi    45.7µs  47.34µs    20891.      848B     2.09
#>  7 cli_vec_plain    1.38ms   1.45ms      677.  817.08KB    21.8 
#>  8 base_vec_plain  25.72µs  26.64µs    34950.      848B     0   
#>  9 cli_txt_ansi     7.41ms   7.69ms      130.   114.6KB     6.40
#> 10 base_txt_ansi   46.97µs  48.62µs    20351.        0B     0   
#> 11 cli_txt_plain  153.97µs 163.16µs     6073.   18.34KB     4.05
#> 12 base_txt_plain  26.43µs  27.23µs    36383.        0B     0
```

### `ansi_trimws()`

``` r

bench::mark(
  cli_ansi        = ansi_trimws(ansi),
  base_ansi       = trimws(ansi),
  cli_plain       = ansi_trimws(plain),
  base_plain      = trimws(plain),
  cli_vec_ansi    = ansi_trimws(vec_ansi),
  base_vec_ansi   = trimws(vec_ansi),
  cli_vec_plain   = ansi_trimws(vec_plain),
  base_vec_plain  = trimws(vec_plain),
  cli_txt_ansi    = ansi_trimws(txt_ansi),
  base_txt_ansi   = trimws(txt_ansi),
  cli_txt_plain   = ansi_trimws(txt_plain),
  base_txt_plain  = trimws(txt_plain),
  check = FALSE
)
```

``` fansi
#> # A tibble: 12 × 6
#>    expression          min   median `itr/sec` mem_alloc `gc/sec`
#>    <bch:expr>     <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#>  1 cli_ansi        52.61µs   57.1µs    16964.        0B    23.4 
#>  2 base_ansi        8.96µs   10.1µs    95761.        0B    19.2 
#>  3 cli_plain       51.73µs   56.3µs    17190.        0B    23.2 
#>  4 base_plain       8.92µs   10.1µs    95848.        0B    19.2 
#>  5 cli_vec_ansi    97.09µs  103.2µs     9479.     7.2KB    12.5 
#>  6 base_vec_ansi   28.25µs   31.1µs    31814.    1.66KB     6.36
#>  7 cli_vec_plain   92.75µs   98.4µs     9947.     7.2KB    14.7 
#>  8 base_vec_plain  25.73µs   27.6µs    35648.    1.66KB     7.13
#>  9 cli_txt_ansi    88.58µs   94.4µs    10382.        0B    14.5 
#> 10 base_txt_ansi   19.53µs   21.3µs    45981.        0B     9.20
#> 11 cli_txt_plain   79.54µs   85.7µs    11421.        0B    14.5 
#> 12 base_txt_plain  17.64µs   19.4µs    50478.        0B    10.1
```

## UTF-8 functions

### `utf8_nchar()`

``` r

bench::mark(
  cli        = utf8_nchar(uni, type = "chars"),
  base       = nchar(uni, "chars"),
  cli_vec    = utf8_nchar(vec_uni, type = "chars"),
  base_vec   = nchar(vec_uni, "chars"),
  cli_txt    = utf8_nchar(txt_uni, type = "chars"),
  base_txt   = nchar(txt_uni, "chars"),
  check = FALSE
)
```

``` fansi
#> # A tibble: 6 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 cli          4.34µs   5.13µs   188239.        0B    18.8 
#> 2 base          561ns 611.06ns  1377017.        0B   138.  
#> 3 cli_vec     12.81µs  13.99µs    70195.      448B     7.02
#> 4 base_vec      7.1µs   7.39µs   133703.      448B     0   
#> 5 cli_txt     13.73µs  14.62µs    67229.        0B     6.72
#> 6 base_txt     8.11µs   8.38µs   118055.        0B     0
```

``` r

bench::mark(
  cli        = utf8_nchar(uni, type = "width"),
  base       = nchar(uni, "width"),
  cli_vec    = utf8_nchar(vec_uni, type = "width"),
  base_vec   = nchar(vec_uni, "width"),
  cli_txt    = utf8_nchar(txt_uni, type = "width"),
  base_txt   = nchar(txt_uni, "width"),
  check = FALSE
)
```

``` fansi
#> # A tibble: 6 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 cli          4.34µs    5.1µs   186842.        0B    37.4 
#> 2 base       831.09ns  891.2ns  1042922.        0B     0   
#> 3 cli_vec     14.87µs     16µs    61122.      448B     6.11
#> 4 base_vec    29.46µs   30.9µs    32173.      448B     0   
#> 5 cli_txt     15.87µs   16.9µs    58235.        0B     5.82
#> 6 base_txt    52.85µs   55.6µs    17582.        0B     0
```

``` r

bench::mark(
  cli        = utf8_nchar(uni, type = "codepoints"),
  base       = nchar(uni, "chars"),
  cli_vec    = utf8_nchar(vec_uni, type = "codepoints"),
  base_vec   = nchar(vec_uni, "chars"),
  cli_txt    = utf8_nchar(txt_uni, type = "codepoints"),
  base_txt   = nchar(txt_uni, "chars"),
  check = FALSE
)
```

``` fansi
#> # A tibble: 6 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 cli          4.73µs   5.49µs   175591.        0B    17.6 
#> 2 base       531.09ns 591.04ns  1520537.        0B     0   
#> 3 cli_vec     11.63µs  12.72µs    76082.      448B     7.61
#> 4 base_vec     7.21µs   7.41µs   132853.      448B     0   
#> 5 cli_txt     12.49µs  13.36µs    72714.        0B    14.5 
#> 6 base_txt     8.17µs   8.35µs   117738.        0B     0
```

### `utf8_substr()`

``` r

bench::mark(
  cli        = utf8_substr(uni, 2, 10),
  base       = substr(uni, 2, 10),
  cli_vec    = utf8_substr(vec_uni, 2, 10),
  base_vec   = substr(vec_uni, 2, 10),
  cli_txt    = utf8_substr(txt_uni, 2, 10),
  base_txt   = substr(txt_uni, 2, 10),
  check = FALSE
)
```

``` fansi
#> # A tibble: 6 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 cli          3.56µs   4.23µs   225497.    22.2KB     22.6
#> 2 base       681.03ns 721.08ns  1246149.        0B      0  
#> 3 cli_vec     16.59µs  17.93µs    54332.     1.7KB     10.9
#> 4 base_vec     4.77µs   4.98µs   197121.      848B      0  
#> 5 cli_txt       3.6µs   4.33µs   221245.        0B     22.1
#> 6 base_txt     3.02µs   3.12µs   310852.        0B      0
```

## Session info

``` r

sessioninfo::session_info()
```

``` fansi
#> ─ Session info ──────────────────────────────────────────────────────
#>  setting  value
#>  version  R version 4.6.2 (2026-10-29)
#>  os       Ubuntu 26.04.1 LTS
#>  system   x86_64, linux-gnu
#>  ui       X11
#>  language en
#>  collate  C.UTF-8
#>  ctype    C.UTF-8
#>  tz       UTC
#>  date     2026-12-13
#>  pandoc   3.8.3 @ /opt/hostedtoolcache/pandoc/3.8.3/x64/ (via rmarkdown)
#>  quarto   NA
#> 
#> ─ Packages ──────────────────────────────────────────────────────────
#>  package     * version    date (UTC) lib source
#>  bench         1.1.4      2025-01-16 [1] RSPM
#>  bslib         0.12.0     2026-08-04 [1] RSPM
#>  cachem        1.1.0      2024-05-16 [1] RSPM
#>  cli         * 3.6.6.9000 2026-12-13 [1] local
#>  codetools     0.2-20     2024-03-31 [3] CRAN (R 4.6.2)
#>  desc          1.4.3      2023-12-10 [1] RSPM
#>  digest        0.6.39     2025-11-19 [1] RSPM
#>  evaluate      1.0.5      2025-08-27 [1] RSPM
#>  fansi       * 1.0.7      2025-11-19 [1] RSPM
#>  fastmap       1.2.0      2024-05-15 [1] RSPM
#>  fs            2.1.0      2026-04-18 [1] RSPM
#>  glue          1.8.1      2026-04-17 [1] RSPM
#>  htmltools     0.5.9      2025-12-04 [1] RSPM
#>  htmlwidgets   1.6.4      2023-12-06 [1] RSPM
#>  jquerylib     0.1.4      2021-04-26 [1] RSPM
#>  jsonlite      2.0.0      2025-03-27 [1] RSPM
#>  knitr         1.52       2026-09-06 [1] RSPM
#>  lifecycle     1.0.5      2026-01-08 [1] RSPM
#>  magrittr      2.0.5      2026-04-04 [1] RSPM
#>  otel          0.3.0      2026-11-07 [1] RSPM
#>  pillar        1.11.1     2025-09-17 [1] RSPM
#>  pkgconfig     2.0.3      2019-09-22 [1] RSPM
#>  pkgdown       2.2.1      2026-07-07 [1] any (@2.2.1)
#>  profmem       0.7.0      2025-05-02 [1] RSPM
#>  R6            2.6.1      2025-02-15 [1] RSPM
#>  ragg          1.6.0      2026-12-09 [1] RSPM
#>  rlang         1.3.0      2026-07-05 [1] RSPM
#>  rmarkdown     2.32       2026-09-01 [1] RSPM
#>  sass          0.5.0      2026-11-20 [1] RSPM
#>  sessioninfo   1.2.4      2026-06-04 [1] RSPM
#>  systemfonts   1.3.6      2026-12-10 [1] RSPM
#>  textshaping   1.1.0      2026-11-20 [1] RSPM
#>  tibble        3.3.1      2026-01-11 [1] RSPM
#>  utf8          1.2.6      2025-06-08 [1] RSPM
#>  vctrs         0.7.4      2026-12-10 [1] RSPM
#>  xfun          0.63       2026-11-30 [1] RSPM
#>  yaml          2.3.12     2025-12-10 [1] RSPM
#> 
#>  [1] /home/runner/work/_temp/Library
#>  [2] /opt/R/4.6.2/lib/R/site-library
#>  [3] /opt/R/4.6.2/lib/R/library
#>  * ── Packages attached to the search path.
#> 
#> ─────────────────────────────────────────────────────────────────────
```
