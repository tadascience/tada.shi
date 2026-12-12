test_that("the installed package ships its public C++ headers", {
  include <- system.file("include", "tada", "shi", package = "tada.shi",
                         mustWork = TRUE)
  headers <- c(
    "all", "conversion", "external_args", "integer", "logical",
    "numeric", "registration", "sexp", "vector"
  )
  sizes <- file.size(file.path(include, headers))
  expect_identical(headers[!is.na(sizes) & sizes > 0], headers)
})
