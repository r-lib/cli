test_that("errors", {
  withr::local_options(cli.width = letters)
  expect_snapshot_error(
    console_width()
  )

  withr::local_options(cli.width = NA_integer_)
  expect_snapshot_error(
    console_width()
  )

  withr::local_options(cli.width = -100L)
  expect_snapshot_error(
    console_width()
  )
})

test_that("width option is used in knitr, not the terminal size", {
  local_mocked_bindings(terminal_width = function() 200L)
  local_mocked_bindings(
    rstudio = list(detect = function() list(type = "not_rstudio"))
  )
  withr::local_options(cli.width = NULL, width = 70L)

  withr::local_options(knitr.in.progress = NULL)
  expect_equal(console_width(), 200L)

  withr::local_options(knitr.in.progress = TRUE)
  expect_equal(console_width(), 70L)

  withr::local_options(cli.width = 90L)
  expect_equal(console_width(), 90L)
})
