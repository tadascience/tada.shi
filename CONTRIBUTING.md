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

## Headers

The canonical C++ headers live in [shi](https://github.com/tadascience/shi).
Do not edit `inst/include/` here: change the headers in shi, then sync
them from a shi commit that has been pushed to GitHub.

```sh
tools/sync-shi.sh ../shi
```

The script replaces `inst/include/tada/` and records the shi commit as
`Config/shi/revision` in `DESCRIPTION`. `tools/check-shi-headers.sh`, run
in CI, fails if the headers differ from that commit.

shi's own validation checks out this repository, copies in shi's
current headers and runs `R CMD check` with downstream packages, so
header changes are tested against the package before they merge in shi.
