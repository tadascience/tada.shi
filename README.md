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
SEXP first(SEXP x, SEXP) { return x; }
}
```

Then run `tada.shi::register_routines()` whenever these functions
change, and commit the files it generates:

- `src/shi-routines.cpp` registers the functions as `.Call` routines in
  the package's `R_init_<package>()`.
- `R/shi-routines.R` gives two ways to call each function from R:
  `api$first(x, y)` first checks the types of the arguments that shi
  converts, and `api_first(x, y)` calls the routine directly, at no
  added cost, for callers that know what they pass. `api` is an
  environment named after the innermost C++ namespace: export it to
  offer `<package>::api$first()`.

They need `useDynLib(<package>, .registration = TRUE, .fixes = "C_")` in
`NAMESPACE`. Functions in nested namespaces, anonymous ones included, are
not registered. See `?tada.shi::register_routines` for the requirements
on the functions, for example an explicit return type.
