api <- shi.answer::api

stopifnot(
  identical(api$answer_int(), 42L),
  identical(api$answer_double(), 42),
  identical(api$answer_integer(), 42L),
  identical(api$answer_numeric(), 42),
  identical(api$answer_for_flag(TRUE), 42L),
  identical(api$answer_for_flag(NA), 42L),
  identical(api$answer_vector(), 42L),
  identical(api$answer_for_vector(c(1L, 2L)), 42L)
)
