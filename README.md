# tada.shi

The R distribution of [shi](https://github.com/tadascience/shi), a C++20
library for interoperability with R.

To use shi from an R package, add `LinkingTo: tada.shi` to
`DESCRIPTION` and set `CXX_STD = CXX20` in `src/Makevars`.
Include `<tada/shi/sexp>`, `<tada/shi/registration>`, or the core
umbrella `<tada/shi/all>`. The package supplies headers through
`LinkingTo`.

## Worked example

[shi.answer](inst/examples/shi.answer/README.md) exports typed C++
functions whose calls return 42, and walks through generating their
bindings with `shi generate-r-bindings` and developing with devtools.
