# Developing tada.shi

Follow the [tidyverse style guide](https://style.tidyverse.org/) for R
code and the workflows in [R Packages](https://r-pkgs.org/) for package
development.

- Use roxygen2 with Markdown for documentation. Regenerate and commit
  `man/` and `NAMESPACE` when their source changes.
- Write focused testthat tests for R functionality as it is added. Test
  the installed headers through a downstream package using `LinkingTo`.
- Keep runtime dependencies lean. Use usethis, devtools and similar
  tools during development as needed.
- Run `R CMD check` on a built source tarball before release.

## Tests

The smoke test checks that the installed package contains its public
headers. It runs on CRAN and needs no compiler.

The integration tests install `tests/testthat/shi.test`, a package that
links to the installed tada.shi, load it, and call the functions of its
`api` environment. They also build a second fixture and the bundled
example. These separate C++20 builds exercise the downstream toolchain
and would add several compilations to CRAN's check of a header-only
package. CI runs them with `NOT_CRAN=true` on Linux, macOS, and Windows.
Run them locally with `devtools::test()` after `devtools::install()`, or
set `NOT_CRAN=true` when running `R CMD check`.

`tests/testthat/shi.test.exports` is the same package with its
functions in `namespace exports`, named by `Config/tada.shi/namespace`
in its `DESCRIPTION`, and the R functions in `exports`. The tests run
against both. Keep their C++ sources identical apart from the namespace.

The generated files, `src/shi-routines.cpp` and `R/shi-routines.R`, are
committed: the tests do not run the generator. After changing the C++
functions, regenerate them in both packages:

```sh
shi generate-r-bindings tests/testthat/shi.test
shi generate-r-bindings tests/testthat/shi.test.exports
```

## Headers

The canonical C++ headers live in [shi](https://github.com/tadascience/shi).
Do not edit `inst/include/` here: change the headers in shi, then sync
them from GitHub. CI fails a pull request whose headers differ from the
recorded shi commit, and points each edited header to shi.

```sh
tools/sync-shi.sh                  # from shi main
tools/sync-shi.sh --ref <branch>   # from a shi branch
```

The script replaces `inst/include/tada/` and records the shi branch and
commit as `Config/shi/ref` and `Config/shi/revision` in `DESCRIPTION`.

### Rules, enforced by CI

- Pull requests check the headers against `Config/shi/revision`.
  Joint pull requests can validate against a shi branch before it merges.
- On `main`, pushes, scheduled runs, and manual runs also require
  `Config/shi/ref` to be `main` and the headers to match the tip of shi
  `main`. For joint work, re-sync from shi `main` before merging the
  tada.shi pull request, even if its header check is already passing.

### Joint work across shi and tada.shi

1. Use the same branch name in both repositories. shi's validation then
   tests its headers against that tada.shi branch instead of `main`.
2. Here, sync from the shi branch: `tools/sync-shi.sh --ref <branch>`.
3. Merge the shi pull request first. Then sync from shi `main`
   (`tools/sync-shi.sh`), push, and merge the tada.shi pull request.

When the daily check fails, shi `main` has changed its headers: sync
from shi `main` in a pull request.

### Versions

tada.shi and shi carry the same version: `Version` in `DESCRIPTION` and
`project(shi VERSION ...)` in shi's `CMakeLists.txt`. shi's validation
finds its installed CMake package with the exact version of tada.shi, so
a version change in only one of them fails shi's CI.

Change the version as joint work, on branches with the same name. shi
`main` validates against tada.shi `main`, so its checks fail between the
two merges. Merge the shi pull request first, then finish the tada.shi
one without delay, as in the joint work steps above: sync from shi
`main`, push, and merge it. Then re-run shi's validation on `main`.
