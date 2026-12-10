for (package in shi_test_packages) {
  describe(package, {
    it("double and int arguments convert exactly, NA included", {
      api <- shi_test_api(package)
      expect_identical(api$identity_double(2.5), 2.5)
      expect_identical(api$identity_double(42L), 42)
      expect_identical(api$identity_double(NA_integer_), NA_real_)
      expect_identical(api$identity_int(42L), 42L)
      expect_identical(api$identity_int(3), 3L)
      expect_identical(api$identity_int(NA_real_), NA_integer_)
      expect_identical(api$identity_int(-2147483647), -2147483647L)
    })

    it("scalar arguments are checked", {
      api <- shi_test_api(package)
      expect_error(api$identity_double("1"), "length-one double or integer")
      expect_error(api$identity_double(c(1, 2)), "length 2")
      expect_error(api$identity_double(TRUE), "got a logical")
      expect_error(api$identity_int(2.5), "whole double")
      expect_error(api$identity_int(3e9), "whole double")
      expect_error(api$identity_logical(1L), "length-one logical")
    })

    it("bool rejects NA, logical keeps it", {
      api <- shi_test_api(package)
      expect_identical(api$identity_bool(TRUE), TRUE)
      expect_identical(api$identity_bool(FALSE), FALSE)
      expect_error(api$identity_bool(NA), "got NA")
      expect_identical(api$identity_logical(NA), NA)
    })

    it("logical follows R's three-valued logic", {
      api <- shi_test_api(package)
      cases <- expand.grid(x = c(TRUE, FALSE, NA), y = c(TRUE, FALSE, NA))
      for (i in seq_len(nrow(cases))) {
        x <- cases$x[[i]]
        y <- cases$y[[i]]
        expect_identical(api$logical_and(x, y), x & y)
        expect_identical(api$logical_or(x, y), x | y)
      }
      expect_identical(api$logical_not(TRUE), FALSE)
      expect_identical(api$logical_not(NA), NA)
    })

    it("integer arithmetic propagates NA and gives NA on overflow", {
      api <- shi_test_api(package)
      expect_identical(api$identity_integer(NA_integer_), NA_integer_)
      expect_identical(api$integer_add(40L, 2L), 42L)
      expect_identical(api$integer_add(1L, NA_integer_), NA_integer_)
      expect_identical(api$integer_add(.Machine$integer.max, 1L), NA_integer_)
      expect_identical(api$integer_add(-.Machine$integer.max, -1L), NA_integer_)
      expect_identical(api$integer_multiply(6L, 7L), 42L)
      expect_identical(api$integer_multiply(65536L, 65536L), NA_integer_)
    })

    it("numeric distinguishes NA from NaN", {
      api <- shi_test_api(package)
      expect_identical(api$identity_numeric(NA_real_), NA_real_)
      expect_identical(api$numeric_kind(1), 0L)
      expect_identical(api$numeric_kind(NA_real_), 1L)
      expect_identical(api$numeric_kind(NaN), 2L)
      expect_identical(api$numeric_divide(84, 2), 42)
      expect_identical(api$numeric_divide(NA_real_, 2), NA_real_)
      expect_identical(api$numeric_divide(NaN, NA_real_), NA_real_)
      expect_identical(api$numeric_divide(0, 0), NaN)
    })
  })
}
