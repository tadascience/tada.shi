test_that("every documented call returns 42", {
  expect_identical(api$answer_int(), 42L)
  expect_identical(api$answer_double(), 42)
  expect_identical(api$answer_integer(), 42L)
  expect_identical(api$answer_numeric(), 42)
  expect_identical(api$answer_for_flag(TRUE), 42L)
  expect_identical(api$answer_for_vector(c(40L, 2L)), 42L)
})

test_that("the wrappers can be called together with with()", {
  expect_identical(
    with(api, c(answer_int(), answer_integer(), answer_for_flag(TRUE))),
    c(42L, 42L, 42L)
  )
})

test_that("the flag must be TRUE", {
  expect_error(api$answer_for_flag(FALSE), "flag must be TRUE")
  expect_error(api$answer_for_flag(NA), "flag must be TRUE")
})

test_that("integer sums propagate NA", {
  expect_identical(api$answer_for_vector(c(1L, 2L)), 3L)
  expect_identical(api$answer_for_vector(c(40L, NA)), NA_integer_)
})
