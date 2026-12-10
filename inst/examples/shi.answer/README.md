# Return 42 from C++

This small R package demonstrates typed C++ bindings. Its functions live in
`src/answer.cpp` under `namespace api`. Every successful call returns 42.

| R call | C++ type demonstrated | R result |
| --- | --- | --- |
| `api$answer_int()` | `int` result | Integer `42L` |
| `api$answer_double()` | `double` result | Double `42` |
| `api$answer_integer()` | `shi::integer` result | Integer `42L` |
| `api$answer_numeric()` | `shi::numeric` result | Double `42` |
| `api$answer_for_flag(TRUE)` | `shi::logical` argument | Integer `42L` |
| `api$answer_vector()` | `std::array<int, 1>` result | Integer vector containing `42L` |
| `api$answer_for_vector(c(1L, 2L))` | `shi::integers_view` argument | Integer `42L` |

The example requires tada.shi headers with the typed scalar and vector
conversions from [shi#30](https://github.com/tadascience/shi/pull/30).
With those headers installed, run this from the example's directory:

```sh
R CMD INSTALL --clean .
```

Then try it in R:

```r
shi.answer::api$answer_numeric()
shi.answer::api$answer_for_flag(NA)
shi.answer::api$answer_vector()
```

To work from the installed example, locate it with
`system.file("examples", "shi.answer", package = "tada.shi")` and copy it to
a writable directory.

## How it fits together

`LinkingTo: tada.shi` makes the headers available and `src/Makevars` selects
C++20. The generated C++ file registers the routines. `NAMESPACE` makes the
registered symbols available to the generated R wrappers and exports their
environment as `shi.answer::api`.

After changing a signature, run `shi generate-r-bindings` from the example's
root and commit the regenerated `src/shi-routines.cpp` and `R/shi-routines.R`.
Both files ship with the example, so the first installation can use them
directly.
