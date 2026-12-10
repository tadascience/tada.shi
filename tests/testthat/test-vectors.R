test_that("views traverse ordinary vectors", {
  api <- shi_test_api()
  expect_identical(api$sum_doubles(c(1.5, -2, 4)), 3.5)
  expect_identical(api$sum_doubles(numeric()), 0)
  expect_identical(api$count_positive(c(-1L, 0L, 3L, 5L)), 2L)
  expect_identical(api$any_true(c(FALSE, NA)), NA)
  expect_identical(api$any_true(c(FALSE, NA, TRUE)), TRUE)
  expect_identical(api$any_true(logical()), FALSE)
  expect_identical(api$sum_raws(as.raw(c(1, 2, 39))), 42L)
  expect_true(api$has_span(c(1, 2)))
})

test_that("views check the vector type without coercing", {
  api <- shi_test_api()
  expect_error(api$sum_doubles(1:3), "expected a double vector, got integer")
  expect_error(api$count_positive(c(1, 2)), "expected a integer vector, got double")
  expect_error(api$sum_raws("a"), "got character")
})

test_that("NA-aware views propagate NA", {
  api <- shi_test_api()
  expect_identical(api$sum_integers(c(40L, 2L)), 42L)
  expect_identical(api$sum_integers(c(40L, NA)), NA_integer_)
  expect_identical(api$sum_integers(c(.Machine$integer.max, 1L)), NA_integer_)
})

test_that("checked element access", {
  api <- shi_test_api()
  expect_identical(api$element(c(5L, 6L, 7L), 1L), 6L)
  expect_error(api$element(c(5L, 6L, 7L), 3L), "out of range")
})

test_that("range results become new vectors", {
  api <- shi_test_api()
  x <- c(1L, NA, 3L)
  expect_identical(api$copy_integers(x), x)
  expect_identical(api$reversed(x), rev(x))
  expect_identical(api$reversed(integer()), integer())
})

test_that("compact sequences are traversed without being materialized", {
  api <- shi_test_api()
  # R makes compact sequences from length 2. Region reads cover 64
  # elements: test lengths around their boundaries.
  for (n in c(2L, 63L, 64L, 65L, 1000L)) {
    s <- seq_len(n)
    expected <- seq_len(n) + 0L
    expect_false(api$has_data_pointer(s))
    expect_identical(api$sum_integers(s), sum(expected))
    expect_identical(api$count_positive(s), n)
    expect_identical(api$copy_integers(s), expected)
    expect_identical(api$reversed(s), rev(expected))
    expect_identical(api$element(s, n - 1L), n)
    expect_false(api$has_data_pointer(s))
  }
})

test_that("views survive garbage collection during traversal", {
  api <- shi_test_api()
  gctorture(TRUE)
  on.exit(gctorture(FALSE))
  result <- api$reversed(seq_len(100L))
  gctorture(FALSE)
  expect_identical(result, 100:1)
})
