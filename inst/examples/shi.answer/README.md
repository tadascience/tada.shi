# Return 42 from C++

Run the commands below from the `shi.answer` directory. You need a C++20
toolchain and an installed version of tada.shi with the typed scalar and
vector conversions from [shi#30](https://github.com/tadascience/shi/pull/30)
and the `dot_call` descriptor from [shi#33](https://github.com/tadascience/shi/pull/33).

## 1. Install the example

The example ships with its generated bindings.

```sh
R CMD INSTALL --clean .
Rscript --vanilla tests/answer.R
```

In a fresh R session, try one of the exported wrappers:

```r
shi.answer::api$answer_for_vector(c(40L, 2L))
# [1] 42
```

| R call | C++ type demonstrated | R result |
| --- | --- | --- |
| `api$answer_int()` | `int` result | Integer `42L` |
| `api$answer_double()` | `double` result | Double `42` |
| `api$answer_integer()` | `shi::integer` result | Integer `42L` |
| `api$answer_numeric()` | `shi::numeric` result | Double `42` |
| `api$answer_for_flag(TRUE)` | `shi::logical` argument checked for `TRUE` | Integer `42L` |
| `api$answer_for_vector(c(40L, 2L))` | Sum of a `shi::vector_view<shi::integer>` | Integer `42L` |

## 2. Add a C++ function

Add this definition inside `namespace api` in [`src/answer.cpp`](src/answer.cpp):

```cpp
double answer_from_parts(double left, double right)
{
    return left + right;
}
```

The namespace selects functions for registration. The C++ definition's
parameter names become the R wrapper's formal arguments.

[DESCRIPTION](DESCRIPTION) declares `LinkingTo: tada.shi`,
[`src/Makevars`](src/Makevars) selects C++20, and
[NAMESPACE](NAMESPACE) makes registered native symbols available to the
wrappers and exports their environment as `shi.answer::api`.

## 3. Regenerate and verify the bindings

For this step, put the [shi command-line tool](https://github.com/tadascience/shi#generate-registration-from-an-r-package-build)
on your `PATH` and use an R installation configured to compile C++20
with Clang.

```sh
shi generate-r-bindings
R CMD INSTALL --clean .
Rscript --vanilla tests/answer.R
Rscript --vanilla -e 'stopifnot(identical(shi.answer::api$answer_from_parts(left = 40, right = 2), 42))'
```

The generator builds and validates a temporary copy before updating
[`src/shi-routines.cpp`](src/shi-routines.cpp) and
[`R/shi-routines.R`](R/shi-routines.R). In the generated C++, look for the
new declaration under `// src/answer.cpp` and its own `dot_call` entry.
The generated R wrapper has `left` and `right` arguments.

Commit the C++ source and both generated files. Regenerate after adding
or removing an exported function, or changing its signature or parameter
names. Package users can install directly from the committed files.
