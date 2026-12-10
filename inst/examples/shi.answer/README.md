# Return 42 from C++

This small R package demonstrates typed C++ bindings. Its functions live in
`src/answer.cpp` under `namespace api`. Each call shown below returns 42.

| R call | C++ type demonstrated | R result |
| --- | --- | --- |
| `api$answer_int()` | `int` result | Integer `42L` |
| `api$answer_double()` | `double` result | Double `42` |
| `api$answer_integer()` | `shi::integer` result | Integer `42L` |
| `api$answer_numeric()` | `shi::numeric` result | Double `42` |
| `api$answer_for_flag(TRUE)` | `shi::logical` argument checked for `TRUE` | Integer `42L` |
| `api$answer_for_vector(c(40L, 2L))` | Sum of a `shi::vector_view<shi::integer>` | Integer `42L` |

The example requires tada.shi headers with the typed scalar and vector
conversions from [shi#30](https://github.com/tadascience/shi/pull/30) and
the `dot_call` descriptor from [shi#33](https://github.com/tadascience/shi/pull/33).
With those headers installed, run this from the example's directory:

```sh
R CMD INSTALL --clean .
```

Then try it in R:

```r
shi.answer::api$answer_numeric()
shi.answer::api$answer_for_flag(TRUE)
shi.answer::api$answer_for_vector(c(40L, 2L))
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
