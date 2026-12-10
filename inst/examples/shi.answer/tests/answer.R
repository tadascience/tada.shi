api <- shi.answer::api

stopifnot(
  identical(api$answer_int(), 42L),
  identical(api$answer_double(), 42),
  identical(api$answer_integer(), 42L),
  identical(api$answer_numeric(), 42),
  identical(api$answer_for_flag(TRUE), 42L),
  inherits(tryCatch(api$answer_for_flag(FALSE), error = identity), "error"),
  inherits(tryCatch(api$answer_for_flag(NA), error = identity), "error"),
  identical(api$answer_for_vector(c(40L, 2L)), 42L),
  identical(api$answer_for_vector(c(1L, 2L)), 3L),
  identical(api$answer_for_vector(c(40L, NA_integer_)), NA_integer_)
)
