test_that("every documented call returns 42", {
  expect_identical(api$answer_int(), 42L)
  expect_identical(api$answer_double(), 42)
  expect_identical(api$answer_integer(), 42L)
  expect_identical(api$answer_numeric(), 42)
  expect_identical(api$answer_for_flag(TRUE), 42L)
  expect_identical(api$answer_for_vector(c(40L, 2L)), 42L)
})

test_that("a function can attach api with local_environment()", {
  path <- search()
  answers <- function(flag) {
    withr::local_environment(api)
    c(answer_int(), answer_integer(), answer_for_flag(flag))
  }
  expect_identical(answers(TRUE), c(42L, 42L, 42L))
  expect_identical(search(), path)
})

test_that("api is a table of functions with an empty parent", {
  expect_identical(parent.env(api), emptyenv())
  expect_true(environmentIsLocked(api))
  expect_error(assign("answer_int", NULL, envir = api), "locked binding")
})

test_that("the flag must be TRUE", {
  expect_error(api$answer_for_flag(FALSE), "flag must be TRUE")
  expect_error(api$answer_for_flag(NA), "flag must be TRUE")
})

test_that("integer sums propagate NA", {
  expect_identical(api$answer_for_vector(c(1L, 2L)), 3L)
  expect_identical(api$answer_for_vector(c(40L, NA)), NA_integer_)
})
