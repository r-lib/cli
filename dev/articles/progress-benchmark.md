# cli progress bar benchmark

## Introduction

We make sure that the timer is not `TRUE`, by setting it to ten hours.

``` r

library(cli)
# 10 hours
cli:::cli_tick_set(10 * 60 * 60 * 1000)
cli_tick_reset()
#> NULL
`__cli_update_due`
#> [1] FALSE
```

## R benchmarks

### The timer

``` r

fun <- function() NULL
ben_st <- bench::mark(
  `__cli_update_due`,
  fun(),
  .Call(ccli_tick_reset),
  interactive(),
  check = FALSE
)
ben_st
#> # A tibble: 4 × 6
#>   expression                  min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr>             <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 __cli_update_due              0     10ns    1.72e8        0B        0
#> 2 fun()                      80ns    100ns    6.55e6        0B        0
#> 3 .Call(ccli_tick_reset)   70.1ns     90ns    1.09e7        0B        0
#> 4 interactive()              10ns   10.1ns    9.43e7        0B        0
```

``` r

ben_st2 <- bench::mark(
  if (`__cli_update_due`) foobar()
)
ben_st2
#> # A tibble: 1 × 6
#>   expression                    min median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr>                  <bch> <bch:>     <dbl> <bch:byt>    <dbl>
#> 1 if (`__cli_update_due`) fo…  10ns 20.1ns 42586031.        0B        0
```

### `cli_progress_along()`

``` r

seq <- 1:100000
ta <- cli_progress_along(seq)
bench::mark(seq[[1]], ta[[1]])
#> # A tibble: 2 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 seq[[1]]     60.1ns   80.1ns 10680386.        0B        0
#> 2 ta[[1]]        80ns   90.1ns  9322090.        0B        0
```

#### `for` loop

This is the baseline:

``` r

f0 <- function(n = 1e5) {
  x <- 0
  seq <- 1:n
  for (i in seq) {
    x <- x + i %% 2
  }
  x
}
```

With progress bars:

``` r

fp <- function(n = 1e5) {
  x <- 0
  seq <- 1:n
  for (i in cli_progress_along(seq)) {
    x <- x + seq[[i]] %% 2
  }
  x
}
```

Overhead per iteration:

``` r

ben_taf <- bench::mark(f0(), fp())
ben_taf
#> # A tibble: 2 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 f0()         18.5ms   18.5ms      53.9    21.6KB     539.
#> 2 fp()         20.7ms   20.7ms      48.3    82.5KB     459.
(ben_taf$median[2] - ben_taf$median[1]) / 1e5
#> [1] 21.5ns
```

``` r

ben_taf2 <- bench::mark(f0(1e6), fp(1e6))
#> Warning: Some expressions had a GC in every iteration; so filtering is
#> disabled.
ben_taf2
#> # A tibble: 2 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 f0(1e+06)     216ms    223ms      4.53        0B     40.7
#> 2 fp(1e+06)     208ms    266ms      3.76     1.9KB     22.6
(ben_taf2$median[2] - ben_taf2$median[1]) / 1e6
#> [1] 42.9ns
```

``` r

ben_taf3 <- bench::mark(f0(1e7), fp(1e7))
#> Warning: Some expressions had a GC in every iteration; so filtering is
#> disabled.
ben_taf3
#> # A tibble: 2 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 f0(1e+07)     2.11s    2.11s     0.473        0B     22.2
#> 2 fp(1e+07)     2.14s    2.14s     0.468     1.9KB     21.5
(ben_taf3$median[2] - ben_taf3$median[1]) / 1e7
#> [1] 2.37ns
```

``` r

ben_taf4 <- bench::mark(f0(1e8), fp(1e8))
#> Warning: Some expressions had a GC in every iteration; so filtering is
#> disabled.
ben_taf4
#> # A tibble: 2 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 f0(1e+08)       20s      20s    0.0500        0B     26.0
#> 2 fp(1e+08)     20.6s    20.6s    0.0486     1.9KB     24.8
(ben_taf4$median[2] - ben_taf4$median[1]) / 1e8
#> [1] 5.69ns
```

#### Mapping with `lapply()`

This is the baseline:

``` r

f0 <- function(n = 1e5) {
  seq <- 1:n
  ret <- lapply(seq, function(x) {
    x %% 2
  })
  invisible(ret)
}
```

With an index vector:

``` r

f01 <- function(n = 1e5) {
  seq <- 1:n
  ret <- lapply(seq_along(seq), function(i) {
    seq[[i]] %% 2
  })
  invisible(ret)
}
```

With progress bars:

``` r

fp <- function(n = 1e5) {
  seq <- 1:n
  ret <- lapply(cli_progress_along(seq), function(i) {
    seq[[i]] %% 2
  })
  invisible(ret)
}
```

Overhead per iteration:

``` r

ben_tam <- bench::mark(f0(), f01(), fp())
#> Warning: Some expressions had a GC in every iteration; so filtering is
#> disabled.
ben_tam
#> # A tibble: 3 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 f0()         67.3ms   89.4ms      8.94     781KB     20.9
#> 2 f01()        70.4ms   76.6ms     12.5      781KB     16.0
#> 3 fp()         76.6ms   90.3ms      9.55     783KB     11.5
(ben_tam$median[3] - ben_tam$median[1]) / 1e5
#> [1] 9.14ns
```

``` r

ben_tam2 <- bench::mark(f0(1e6), f01(1e6), fp(1e6))
#> Warning: Some expressions had a GC in every iteration; so filtering is
#> disabled.
ben_tam2
#> # A tibble: 3 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 f0(1e+06)  676.76ms 676.76ms     1.48     7.63MB    10.3 
#> 2 f01(1e+06)    1.33s    1.33s     0.754    7.63MB     6.03
#> 3 fp(1e+06)     2.19s    2.19s     0.456    7.63MB     2.28
(ben_tam2$median[3] - ben_tam2$median[1]) / 1e6
#> [1] 1.52µs
(ben_tam2$median[3] - ben_tam2$median[2]) / 1e6
#> [1] 868ns
```

#### Mapping with purrr

This is the baseline:

``` r

f0 <- function(n = 1e5) {
  seq <- 1:n
  ret <- purrr::map(seq, function(x) {
    x %% 2
  })
  invisible(ret)
}
```

With index vector:

``` r

f01 <- function(n = 1e5) {
  seq <- 1:n
  ret <- purrr::map(seq_along(seq), function(i) {
    seq[[i]] %% 2
  })
  invisible(ret)
}
```

With progress bars:

``` r

fp <- function(n = 1e5) {
  seq <- 1:n
  ret <- purrr::map(cli_progress_along(seq), function(i) {
    seq[[i]] %% 2
  })
  invisible(ret)
}
```

Overhead per iteration:

``` r

ben_pur <- bench::mark(f0(), f01(), fp())
ben_pur
#> # A tibble: 3 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 f0()         48.6ms   50.3ms      19.6    1.44MB     8.39
#> 2 f01()        58.1ms   60.9ms      15.9   781.3KB     6.36
#> 3 fp()         59.5ms   61.4ms      15.6  783.26KB     6.22
(ben_pur$median[3] - ben_pur$median[1]) / 1e5
#> [1] 111ns
(ben_pur$median[3] - ben_pur$median[2]) / 1e5
#> [1] 5.28ns
```

``` r

ben_pur2 <- bench::mark(f0(1e6), f01(1e6), fp(1e6))
#> Warning: Some expressions had a GC in every iteration; so filtering is
#> disabled.
ben_pur2
#> # A tibble: 3 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 f0(1e+06)  690.07ms 690.07ms     1.45     7.63MB     4.35
#> 2 f01(1e+06) 862.88ms 862.88ms     1.16     7.63MB     4.64
#> 3 fp(1e+06)     1.16s    1.16s     0.863    7.63MB     2.59
(ben_pur2$median[3] - ben_pur2$median[1]) / 1e6
#> [1] 468ns
(ben_pur2$median[3] - ben_pur2$median[2]) / 1e6
#> [1] 295ns
```

### `ticking()`

``` r

f0 <- function(n = 1e5) {
  i <- 0
  x <- 0 
  while (i < n) {
    x <- x + i %% 2
    i <- i + 1
  }
  x
}
```

``` r

fp <- function(n = 1e5) {
  i <- 0
  x <- 0 
  while (ticking(i < n)) {
    x <- x + i %% 2
    i <- i + 1
  }
  x
}
```

``` r

ben_tk <- bench::mark(f0(), fp())
#> Warning: Some expressions had a GC in every iteration; so filtering is
#> disabled.
ben_tk
#> # A tibble: 2 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 f0()        20.84ms  31.41ms    29.2      39.3KB     3.90
#> 2 fp()          2.88s    2.88s     0.347   100.8KB     3.82
(ben_tk$median[2] - ben_tk$median[1]) / 1e5
#> [1] 28.5µs
```

### Traditional API

``` r

f0 <- function(n = 1e5) {
  x <- 0
  for (i in 1:n) {
    x <- x + i %% 2
  }
  x
}
```

``` r

fp <- function(n = 1e5) {
  cli_progress_bar(total = n)
  x <- 0
  for (i in 1:n) {
    x <- x + i %% 2
    cli_progress_update()
  }
  x
}
```

``` r

ff <- function(n = 1e5) {
  cli_progress_bar(total = n)
  x <- 0
  for (i in 1:n) {
    x <- x + i %% 2
    if (`__cli_update_due`) cli_progress_update()
  }
  x
}
```

``` r

ben_api <- bench::mark(f0(), ff(), fp())
#> Warning: Some expressions had a GC in every iteration; so filtering is
#> disabled.
ben_api
#> # A tibble: 3 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 f0()        26.02ms  46.51ms    22.5      18.7KB     3.75
#> 2 ff()        24.99ms  49.86ms    20.3      27.6KB     1.85
#> 3 fp()          2.68s    2.68s     0.374    25.1KB     2.24
(ben_api$median[3] - ben_api$median[1]) / 1e5
#> [1] 26.3µs
(ben_api$median[2] - ben_api$median[1]) / 1e5
#> [1] 33.5ns
```

``` r

ben_api2 <- bench::mark(f0(1e6), ff(1e6), fp(1e6))
#> Warning: Some expressions had a GC in every iteration; so filtering is
#> disabled.
ben_api2
#> # A tibble: 3 × 6
#>   expression      min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 f0(1e+06)   205.2ms  207.3ms    4.74          0B     6.32
#> 2 ff(1e+06)   250.9ms  251.7ms    3.97      1.91KB     3.97
#> 3 fp(1e+06)     13.3s    13.3s    0.0752    1.91KB     4.51
(ben_api2$median[3] - ben_api2$median[1]) / 1e6
#> [1] 13.1µs
(ben_api2$median[2] - ben_api2$median[1]) / 1e6
#> [1] 44.3ns
```

## C benchmarks

Baseline function:

``` c
SEXP test_baseline() {
  int i;
  int res = 0;
  for (i = 0; i < 2000000000; i++) {
    res += i % 2;
  }
  return ScalarInteger(res);
}
```

Switch + modulo check:

``` c
SEXP test_modulo(SEXP progress) {
  int i;
  int res = 0;
  int progress_ = LOGICAL(progress)[0];
  for (i = 0; i < 2000000000; i++) {
    if (i % 10000 == 0 && progress_) cli_progress_set(R_NilValue, i);
    res += i % 2;
  }
  return ScalarInteger(res);
}
```

cli progress bar API:

``` c
SEXP test_cli() {
  int i;
  int res = 0;
  SEXP bar = PROTECT(cli_progress_bar(2000000000, NULL));
  for (i = 0; i < 2000000000; i++) {
    if (CLI_SHOULD_TICK) cli_progress_set(bar, i);
    res += i % 2;
  }
  cli_progress_done(bar);
  UNPROTECT(1);
  return ScalarInteger(res);
}
```

``` c
SEXP test_cli_unroll() {
  int i = 0;
  int res = 0;
  SEXP bar = PROTECT(cli_progress_bar(2000000000, NULL));
  int s, final, step = 2000000000 / 100000;
  for (s = 0; s < 100000; s++) {
    if (CLI_SHOULD_TICK) cli_progress_set(bar, i);
    final = (s + 1) * step;
    for (i = s * step; i < final; i++) {
      res += i % 2;
    }
  }
  cli_progress_done(bar);
  UNPROTECT(1);
  return ScalarInteger(res);
}
```

``` r

library(progresstest)
ben_c <- bench::mark(
  test_baseline(),
  test_modulo(),
  test_cli(),
  test_cli_unroll()
)
ben_c
#> # A tibble: 4 × 6
#>   expression             min   median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr>        <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
#> 1 test_baseline()      127ms    128ms      7.79    2.08KB        0
#> 2 test_modulo()        741ms    741ms      1.35    2.24KB        0
#> 3 test_cli()           491ms    494ms      2.02   24.11KB        0
#> 4 test_cli_unroll()    126ms    127ms      7.87    3.58KB        0
(ben_c$median[3] - ben_c$median[1]) / 2000000000
#> [1] 1ns
```

## Display update

We only update the display a fixed number of times per second.
(Currently maximum five times per second.)

Let’s measure how long a single update takes.

### Iterator with a bar

``` r

cli_progress_bar(total = 100000)
bench::mark(cli_progress_update(force = TRUE), max_iterations = 10000)
#> ■                                  0% | ETA:  3m
#> ■                                  0% | ETA:  1h
#> ■                                  0% | ETA: 42m
#> ■                                  0% | ETA: 33m
#> ■                                  0% | ETA: 27m
#> ■                                  0% | ETA: 24m
#> ■                                  0% | ETA: 21m
#> ■                                  0% | ETA: 19m
#> ■                                  0% | ETA: 18m
#> ■                                  0% | ETA: 16m
#> ■                                  0% | ETA: 15m
#> ■                                  0% | ETA: 15m
#> ■                                  0% | ETA: 14m
#> ■                                  0% | ETA: 13m
#> ■                                  0% | ETA: 13m
#> ■                                  0% | ETA: 12m
#> ■                                  0% | ETA: 12m
#> ■                                  0% | ETA: 12m
#> ■                                  0% | ETA: 11m
#> ■                                  0% | ETA: 11m
#> ■                                  0% | ETA: 11m
#> ■                                  0% | ETA: 10m
#> ■                                  0% | ETA: 10m
#> ■                                  0% | ETA: 10m
#> ■                                  0% | ETA: 10m
#> ■                                  0% | ETA: 10m
#> ■                                  0% | ETA: 10m
#> ■                                  0% | ETA: 10m
#> ■                                  0% | ETA: 10m
#> ■                                  0% | ETA:  9m
#> ■                                  0% | ETA:  9m
#> ■                                  0% | ETA:  9m
#> ■                                  0% | ETA:  9m
#> ■                                  0% | ETA:  9m
#> ■                                  0% | ETA:  9m
#> ■                                  0% | ETA:  9m
#> ■                                  0% | ETA:  9m
#> ■                                  0% | ETA:  9m
#> ■                                  0% | ETA:  9m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  8m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  7m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> ■                                  0% | ETA:  6m
#> # A tibble: 1 × 6
#>   expression                    min median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr>                 <bch:> <bch:>     <dbl> <bch:byt>    <dbl>
#> 1 cli_progress_update(force… 3.17ms 3.27ms      302.    1.44MB     4.11
cli_progress_done()
```

### Iterator without a bar

``` r

cli_progress_bar(total = NA)
bench::mark(cli_progress_update(force = TRUE), max_iterations = 10000)
#> ⠙ 1 done (810/s) | 2ms
#> ⠹ 2 done (124/s) | 17ms
#> ⠸ 3 done (148/s) | 21ms
#> ⠼ 4 done (165/s) | 25ms
#> ⠴ 5 done (178/s) | 29ms
#> ⠦ 6 done (187/s) | 33ms
#> ⠧ 7 done (181/s) | 39ms
#> ⠇ 8 done (187/s) | 43ms
#> ⠏ 9 done (193/s) | 47ms
#> ⠋ 10 done (197/s) | 51ms
#> ⠙ 11 done (201/s) | 55ms
#> ⠹ 12 done (205/s) | 59ms
#> ⠸ 13 done (208/s) | 63ms
#> ⠼ 14 done (211/s) | 67ms
#> ⠴ 15 done (214/s) | 71ms
#> ⠦ 16 done (216/s) | 75ms
#> ⠧ 17 done (218/s) | 78ms
#> ⠇ 18 done (220/s) | 82ms
#> ⠏ 19 done (222/s) | 86ms
#> ⠋ 20 done (223/s) | 90ms
#> ⠙ 21 done (225/s) | 94ms
#> ⠹ 22 done (226/s) | 98ms
#> ⠸ 23 done (227/s) | 102ms
#> ⠼ 24 done (228/s) | 106ms
#> ⠴ 25 done (229/s) | 110ms
#> ⠦ 26 done (230/s) | 114ms
#> ⠧ 27 done (231/s) | 118ms
#> ⠇ 28 done (232/s) | 121ms
#> ⠏ 29 done (232/s) | 126ms
#> ⠋ 30 done (232/s) | 130ms
#> ⠙ 31 done (233/s) | 134ms
#> ⠹ 32 done (233/s) | 138ms
#> ⠸ 33 done (233/s) | 142ms
#> ⠼ 34 done (233/s) | 146ms
#> ⠴ 35 done (233/s) | 150ms
#> ⠦ 36 done (234/s) | 155ms
#> ⠧ 37 done (234/s) | 159ms
#> ⠇ 38 done (234/s) | 163ms
#> ⠏ 39 done (234/s) | 167ms
#> ⠋ 40 done (234/s) | 171ms
#> ⠙ 41 done (235/s) | 175ms
#> ⠹ 42 done (235/s) | 179ms
#> ⠸ 43 done (235/s) | 183ms
#> ⠼ 44 done (235/s) | 187ms
#> ⠴ 45 done (236/s) | 192ms
#> ⠦ 46 done (236/s) | 196ms
#> ⠧ 47 done (236/s) | 200ms
#> ⠇ 48 done (236/s) | 204ms
#> ⠏ 49 done (237/s) | 208ms
#> ⠋ 50 done (237/s) | 212ms
#> ⠙ 51 done (237/s) | 216ms
#> ⠹ 52 done (237/s) | 220ms
#> ⠸ 53 done (238/s) | 224ms
#> ⠼ 54 done (238/s) | 228ms
#> ⠴ 55 done (238/s) | 232ms
#> ⠦ 56 done (238/s) | 236ms
#> ⠧ 57 done (238/s) | 240ms
#> ⠇ 58 done (237/s) | 245ms
#> ⠏ 59 done (237/s) | 249ms
#> ⠋ 60 done (237/s) | 253ms
#> ⠙ 61 done (238/s) | 257ms
#> ⠹ 62 done (233/s) | 266ms
#> ⠸ 63 done (231/s) | 273ms
#> ⠼ 64 done (231/s) | 278ms
#> ⠴ 65 done (226/s) | 288ms
#> ⠦ 66 done (221/s) | 299ms
#> ⠧ 67 done (218/s) | 308ms
#> ⠇ 68 done (215/s) | 318ms
#> ⠏ 69 done (212/s) | 326ms
#> ⠋ 70 done (212/s) | 330ms
#> ⠙ 71 done (213/s) | 334ms
#> ⠹ 72 done (213/s) | 338ms
#> ⠸ 73 done (214/s) | 342ms
#> ⠼ 74 done (214/s) | 346ms
#> ⠴ 75 done (215/s) | 350ms
#> ⠦ 76 done (215/s) | 354ms
#> ⠧ 77 done (216/s) | 358ms
#> ⠇ 78 done (216/s) | 361ms
#> ⠏ 79 done (217/s) | 365ms
#> ⠋ 80 done (217/s) | 369ms
#> ⠙ 81 done (218/s) | 373ms
#> ⠹ 82 done (218/s) | 377ms
#> ⠸ 83 done (218/s) | 381ms
#> ⠼ 84 done (219/s) | 385ms
#> ⠴ 85 done (219/s) | 389ms
#> ⠦ 86 done (219/s) | 392ms
#> ⠧ 87 done (220/s) | 396ms
#> ⠇ 88 done (220/s) | 400ms
#> ⠏ 89 done (221/s) | 404ms
#> ⠋ 90 done (221/s) | 408ms
#> ⠙ 91 done (221/s) | 412ms
#> ⠹ 92 done (222/s) | 416ms
#> ⠸ 93 done (222/s) | 419ms
#> ⠼ 94 done (222/s) | 423ms
#> ⠴ 95 done (223/s) | 427ms
#> ⠦ 96 done (223/s) | 431ms
#> ⠧ 97 done (223/s) | 435ms
#> ⠇ 98 done (224/s) | 439ms
#> ⠏ 99 done (224/s) | 442ms
#> ⠋ 100 done (224/s) | 446ms
#> ⠙ 101 done (225/s) | 450ms
#> ⠹ 102 done (225/s) | 454ms
#> ⠸ 103 done (225/s) | 458ms
#> ⠼ 104 done (226/s) | 462ms
#> ⠴ 105 done (226/s) | 466ms
#> ⠦ 106 done (226/s) | 469ms
#> ⠧ 107 done (226/s) | 473ms
#> ⠇ 108 done (227/s) | 477ms
#> ⠏ 109 done (227/s) | 481ms
#> ⠋ 110 done (227/s) | 485ms
#> ⠙ 111 done (227/s) | 489ms
#> ⠹ 112 done (228/s) | 492ms
#> ⠸ 113 done (228/s) | 496ms
#> ⠼ 114 done (228/s) | 500ms
#> ⠴ 115 done (229/s) | 504ms
#> ⠦ 116 done (229/s) | 508ms
#> ⠧ 117 done (229/s) | 512ms
#> ⠇ 118 done (229/s) | 515ms
#> # A tibble: 1 × 6
#>   expression                    min median `itr/sec` mem_alloc `gc/sec`
#>   <bch:expr>                 <bch:> <bch:>     <dbl> <bch:byt>    <dbl>
#> 1 cli_progress_update(force… 3.77ms 3.91ms      237.     266KB     4.12
cli_progress_done()
```
