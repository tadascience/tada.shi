# tada.shi

The R distribution of [shi](https://github.com/tadascience/shi), a C++20
library for interoperability with R.

To use shi from an R package, add `LinkingTo: tada.shi` to
`DESCRIPTION` and set `CXX_STD = CXX20` in `src/Makevars`.
Include `<tada/shi/sexp>`, `<tada/shi/registration>`, or the core
umbrella `<tada/shi/all>`. The package supplies headers through
`LinkingTo`.

## Why tada.shi?

The name joins `tada` from tada.science with `shi`, the C++ library
whose headers this package ships. Say it aloud and you get Tadashi
Hamada, the builder of Baymax in *Big Hero 6*. It’s a nod to building
things that help people. [Big Hero 6](https://movies.disney.com/big-hero-6)

[![Tadashi Hamada working on Baymax in Big Hero 6](https://media1.tenor.com/m/lOg2wZOwI0UAAAAd/big-hero6-tadashi-hamada.gif)](https://tenor.com/view/big-hero6-tadashi-hamada-im-not-giving-up-on-you-disney-gif-15862657)

## Worked example

[shi.answer](inst/examples/shi.answer/README.md) exports typed C++
functions whose calls return 42, and walks through generating their
bindings with `shi generate-r-bindings` and developing with devtools.
