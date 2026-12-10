for (package in shi_test_packages) {
  describe(package, {
    it("SEXP and sexp arguments and results pass through", {
      api <- shi_test_api(package)
      value <- list(a = 1L, b = "R")
      expect_identical(api$identity_sexp(value), value)
      expect_identical(api$first(value, NULL), value)
      expect_null(api$nothing())
    })

    it("R functions take the C++ parameter names", {
      api <- shi_test_api(package)
      expect_named(formals(api$first), c("x", "ignored"))
      expect_identical(api$first(ignored = 2, x = 1), 1)
    })

    it("C++ exceptions become R errors", {
      api <- shi_test_api(package)
      expect_error(api$fail(), "failure in C++", fixed = TRUE)
      # The routine still works after an error.
      expect_error(api$fail(), "failure in C++", fixed = TRUE)
      expect_null(api$nothing())
    })

    it(".External routines take any arguments", {
      api <- shi_test_api(package)
      expect_named(formals(api$count_args), "...")
      expect_identical(api$count_args(), 0L)
      expect_identical(api$count_args(1, "a", NULL), 3L)
      expect_identical(api$count_named(1, b = 2, c = 3), 2L)
      expect_identical(do.call(api$count_args, as.list(seq_len(100L))), 100L)
    })

    it("api is a locked table of functions", {
      api <- shi_test_api(package)
      expect_identical(parent.env(api), emptyenv())
      expect_true(environmentIsLocked(api))
      expect_error(assign("added", 1, envir = api), "locked environment")
      # Installation drops binding locks: R_init locks them on every load.
      expect_true(bindingIsLocked("fail", api))
      expect_error(assign("fail", NULL, envir = api), "locked binding")
      expect_true(is.function(api$fail))
    })
  })
}

test_that("a package can register another namespace", {
  exports <- shi_test_api("shi.test.exports")
  namespace <- asNamespace("shi.test.exports")
  expect_identical(getExportedValue("shi.test.exports", "exports"), exports)
  expect_false(exists("api", envir = namespace, inherits = FALSE))
  expect_setequal(ls(exports), ls(shi_test_api("shi.test")))
})
