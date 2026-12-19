test_that("cli_progress_bar", {
  withr::local_options(cli.dynamic = FALSE, cli.ansi = FALSE)
  fun <- function() {
    bar <- cli_progress_bar(
      name = "name",
      status = "status",
      format = "{cli::pb_spin} {cli::pb_name}{cli::pb_status}{cli::pb_current}"
    )
    cli_progress_update(force = TRUE)
    cli_progress_done(id = bar)
  }
  expect_snapshot(capture_cli_messages(fun()))
})

test_that("custom format needs a format string", {
  expect_snapshot(error = TRUE, {
    cli_progress_bar(type = "custom")
  })
})

test_that("removes previous progress bar", {
  withr::local_options(cli.dynamic = FALSE, cli.ansi = FALSE)
  fun <- function() {
    bar <- cli_progress_bar(
      format = "first",
      format_done = "first done",
      clear = FALSE
    )
    cli_progress_update(force = TRUE)
    bar2 <- cli_progress_bar(
      format = "second",
      format_done = "second done",
      clear = FALSE
    )
    cli_progress_update(force = TRUE)
  }

  expect_snapshot(capture_cli_messages(fun()))
})

test_that("backend methods are called", {
  withr::local_options(cli.progress_handlers_only = "logger")
  fun <- function() {
    cli_progress_bar()
    cli_progress_update(force = TRUE)
    cli_progress_done()
  }
  out <- capture_output(fun())
  expect_match(out, "created.*added.*updated.*terminated")
})

test_that("update errors if no progress bar", {
  fun <- function() {
    cli_progress_update()
  }
  expect_snapshot(
    error = TRUE,
    fun(),
    transform = transform_env
  )

  fun <- function() {
    cli_progress_output("boo")
  }
  expect_snapshot(error = TRUE, fun(), transform = transform_env)

  envkey <- NULL
  fun <- function() {
    envkey <<- format(environment())
    clienv$progress_ids[[envkey]] <- "foobar"
    cli_progress_update()
  }
  expect_snapshot(error = TRUE, fun())

  envkey <- NULL
  fun <- function() {
    envkey <<- format(environment())
    clienv$progress_ids[[envkey]] <- "foobar"
    cli_progress_output("booboo")
  }
  expect_snapshot(error = TRUE, fun())

  clienv$progress_ids[[envkey]] <- NULL
})

test_that("cli_progress_update can update status", {
  withr::local_options(cli.dynamic = FALSE, cli.ansi = FALSE)
  fun <- function() {
    bar <- cli_progress_bar(
      name = "name",
      status = "status",
      format = "{cli::pb_spin} {cli::pb_name}{cli::pb_status}{cli::pb_current}"
    )
    cli_progress_update(force = TRUE)
    cli_progress_update(status = "new status", force = TRUE)
    cli_progress_done(id = bar)
  }
  expect_snapshot(capture_cli_messages(fun()))
})

test_that("cli_progress_update can update extra data", {
  withr::local_options(cli.dynamic = FALSE, cli.ansi = FALSE)
  fun <- function() {
    bar <- cli_progress_bar(
      format = "Extra: {cli::pb_extra$foo}",
      extra = list(foo = "bar")
    )
    cli_progress_update(force = TRUE)
    cli_progress_update(extra = list(foo = "baz"), force = TRUE)
    cli_progress_done(id = bar)
  }
  expect_snapshot(capture_cli_messages(fun()))
})

test_that("update set", {
  withr::local_options(cli.dynamic = FALSE, cli.ansi = FALSE)
  fun <- function() {
    bar <- cli_progress_bar(
      name = "name",
      total = 100,
      format = "{cli::pb_name}{cli::pb_status}{cli::pb_current}/{cli::pb_total}"
    )
    cli_progress_update(force = TRUE)
    cli_progress_update(force = TRUE, set = 50)
    cli_progress_done(id = bar)
  }
  expect_snapshot(capture_cli_messages(fun()))
})

test_that("update set outside of 0..total", {
  withr::local_options(cli.dynamic = FALSE, cli.ansi = FALSE)
  fun <- function(set) {
    bar <- cli_progress_bar(total = 10, format = "{cli::pb_bar}")
    cli_progress_update(force = TRUE, set = set)
    cli_progress_done(id = bar)
  }
  expect_no_error(capture_cli_messages(fun(-1)))
  expect_no_error(capture_cli_messages(fun(11)))
})

test_that("format changes if we (un)learn total", {
  withr::local_options(cli.dynamic = FALSE, cli.ansi = FALSE)
  fun <- function() {
    bar <- cli_progress_bar(
      name = "name",
      total = NA,
    )
    cli_progress_update(force = TRUE)
    cli_progress_update(force = TRUE, set = 50, total = 100)
    cli_progress_update(force = TRUE, set = 75, total = NA)
    cli_progress_done(id = bar)
  }
  out <- fix_times(capture_cli_messages(fun()))
  expect_snapshot(out)
})

test_that("auto-terminate", {
  withr::local_options(cli.dynamic = FALSE, cli.ansi = FALSE)
  fun <- function() {
    bar <- cli_progress_bar(
      total = 10,
      format = "first",
      format_done = "first done",
      clear = FALSE
    )
    cli_progress_update(force = TRUE)
    cli_progress_update(force = TRUE, set = 10)
    cli_text("First is done by now.\n")
    bar2 <- cli_progress_bar(
      format = "second",
      format_done = "second done",
      clear = FALSE
    )
    cli_progress_update(force = TRUE)
  }

  expect_snapshot(capture_cli_messages(fun()))
})

test_that("done does nothing if no progress bar", {
  fun <- function() {
    cli_progress_done()
  }
  expect_true(fun())
})

test_that("cli_progress_output", {
  skip_if_not_installed("testthat", "3.1.2")
  withr::local_options(cli.dynamic = TRUE, cli.ansi = TRUE)
  fun <- function() {
    bar <- cli_progress_bar(total = 10, format = "first")
    cli_progress_update(force = TRUE)
    cli_progress_output("just {1} text{?s}")
    cli_progress_update(force = TRUE)
  }

  expect_snapshot(capture_cli_messages(fun()))

  withr::local_options(cli.dynamic = TRUE, cli.ansi = FALSE)
  expect_snapshot(capture_cli_messages(fun()))
})

test_that("cli_progress_bar handles Inf like NA", {
  withr::local_options(cli.dynamic = FALSE, cli.ansi = FALSE)
  fun <- function(total) {
    bar <- cli_progress_bar(
      name = "name",
      format = "{cli::pb_name}{cli::pb_current}",
      total = total
    )
    cli_progress_update(force = TRUE)
    cli_progress_done(id = bar)
  }
  expect_equal(
    capture_cli_messages(fun(total = NA)),
    capture_cli_messages(fun(total = Inf))
  )
})

test_that("no progress bar when quiet = TRUE", {
  fun <- function() {
    bar <- cli_progress_bar(
      name = "name",
      quiet = TRUE
    )
    for (i in 1:100) {
      Sys.sleep(5 / 100)
      cli_progress_update(id = bar)
    }
  }

  # No messages to display
  expect_snapshot(capture_cli_messages(fun()))
})

test_that("cli_progress_get resolves the current bar and explicit IDs", {
  withr::local_options(cli.progress_handlers_only = character())
  test <- function() {
    id <- cli_progress_bar()
    other <- cli_progress_bar(current = FALSE)
    expect_identical(cli_progress_get(), cli_progress_get(id))
    expect_identical(cli_progress_get(other)$id, other)
    expect_snapshot(error = TRUE, cli_progress_get(1L))
  }
  test()
  expect_snapshot(error = TRUE, cli_progress_get("missing"))
  expect_snapshot(error = TRUE, cli_progress_get(), transform = transform_env)
})
