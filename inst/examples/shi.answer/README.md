# Return 42 from C++

shi.answer exposes ordinary C++ functions to R. Each one returns 42, and
each shows how a C++ type crosses into R.

The example ships with tada.shi and builds against the headers of the
same tada.shi version. You need a C++20 toolchain,
[devtools](https://devtools.r-lib.org/) and [withr](https://withr.r-lib.org/).

## 1. Install and call the example

The example ships with its generated bindings. Install it from where
tada.shi installed it:

```r
devtools::install(system.file("examples", "shi.answer", package = "tada.shi"))
library(shi.answer)

api$answer_for_vector(c(40L, 2L))
#> [1] 42
```

Each C++ function in `namespace api` is an R function in `api`, called
as `api$name()`. `api` is an environment, so a function that calls
several of them can attach it with
[`withr::local_environment()`](https://withr.r-lib.org/reference/with_environment.html)
instead of repeating `api$`. It stays attached until the function
returns:

```r
answers <- function(flag) {
  withr::local_environment(api)
  c(answer_int(), answer_integer(), answer_for_flag(flag))
}
answers(TRUE)
#> [1] 42 42 42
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

Changing the example needs a writable copy:

```r
file.copy(system.file("examples", "shi.answer", package = "tada.shi"),
          ".", recursive = TRUE)
setwd("shi.answer")
devtools::test()
```

Add this definition inside `namespace api` in [`src/answer.cpp`](src/answer.cpp):

```cpp
double answer_from_parts(double left, double right)
{
    return left + right;
}
```

Being in the namespace is what exports the function. The parameter
names of the C++ definition become the arguments of its R function.

[DESCRIPTION](DESCRIPTION) declares `LinkingTo: tada.shi`,
[`src/Makevars`](src/Makevars) selects C++20, and
[NAMESPACE](NAMESPACE) makes the registered native symbols available to
the R functions and exports `api`.

## 3. Regenerate the bindings

Put the [shi command-line tool](https://github.com/tadascience/shi#generate-registration-from-an-r-package-build)
on your `PATH`. It needs R configured to compile C++20 with Clang. From
the `shi.answer` directory:

```sh
shi generate-r-bindings
```

The generator builds and checks a temporary copy of the package before
updating [`src/shi-routines.cpp`](src/shi-routines.cpp) and
[`R/shi-routines.R`](R/shi-routines.R). In the generated C++, the new
declaration appears under `// src/answer.cpp` with its own `dot_call`
entry.

Then try the new function and rerun the tests:

```r
devtools::load_all()
api$answer_from_parts(left = 40, right = 2)
#> [1] 42
devtools::test()
```

Commit the C++ source together with both generated files, so that the
package installs without the generator. Regenerate after adding or
removing a function in `namespace api`, or changing its signature or
parameter names.
