# tada.shi

The R distribution of [shi](https://github.com/tadascience/shi), a C++20
library for interoperability with R.

To use shi from an R package, add `LinkingTo: tada.shi` to
`DESCRIPTION` and set `CXX_STD = CXX20` in `src/Makevars`.
Include `<tada/shi/sexp>`, `<tada/shi/registration>`, or the core
umbrella `<tada/shi/all>`. The package supplies headers through
`LinkingTo`.

## Registering native routines

Put the functions to call from R in a C++ namespace, `api` by default.
They need no annotation:

```cpp
#include <tada/shi/all>

namespace api
{
SEXP first(SEXP x, SEXP y) { return x; }
}
```

Generate the R/C++ shim with `tada.shi::register_routines()` or its short
alias `tada.shi::m()` whenever these functions change. Commit the generated
files:

- `src/shi-routines.cpp` registers the functions as `.Call` routines in
  the package's `R_init_<package>()`.
- `R/shi-routines.R` defines `api$first(x, y)`, which calls the routine
  directly: `.Call(C_first, x, y)`. The C++ conversions check the
  arguments. `api` is an environment named after the innermost C++
  namespace: export it to offer `<package>::api$first()`.

This needs `useDynLib(<package>, .registration = TRUE, .fixes = "C_")` in
`NAMESPACE`. Functions in nested namespaces, anonymous ones included, are
not registered. See `?tada.shi::register_routines` for the requirements
on the functions, for example an explicit return type.

The installed package also includes a script for shell or pixi tasks.
Run it from the package directory you want to update:

```sh
Rscript --vanilla "$(Rscript --vanilla -e 'cat(system.file("exec", "generate.R", package = "tada.shi", mustWork = TRUE))')"
```

Pass a package directory after the script path to generate for a
different package.
