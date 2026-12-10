test_that("SEXP and sexp arguments and results pass through", {
  api <- shi_test_api()
  value <- list(a = 1L, b = "R")
  expect_identical(api$identity_sexp(value), value)
  expect_identical(api$first(value, NULL), value)
  expect_null(api$nothing())
})

test_that("R functions take the C++ parameter names", {
  api <- shi_test_api()
  expect_named(formals(api$first), c("x", "ignored"))
  expect_identical(api$first(ignored = 2, x = 1), 1)
})

test_that("C++ exceptions become R errors", {
  api <- shi_test_api()
  expect_error(api$fail(), "failure in C++", fixed = TRUE)
  # The routine still works after an error.
  expect_error(api$fail(), "failure in C++", fixed = TRUE)
  expect_null(api$nothing())
})

test_that(".External routines take any arguments", {
  api <- shi_test_api()
  expect_named(formals(api$count_args), "...")
  expect_identical(api$count_args(), 0L)
  expect_identical(api$count_args(1, "a", NULL), 3L)
  expect_identical(api$count_named(1, b = 2, c = 3), 2L)
  expect_identical(do.call(api$count_args, as.list(seq_len(100L))), 100L)
})

test_that("api is a locked table of functions", {
  api <- shi_test_api()
  expect_identical(parent.env(api), emptyenv())
  expect_true(environmentIsLocked(api))
  expect_error(assign("added", 1, envir = api), "locked environment")
})
