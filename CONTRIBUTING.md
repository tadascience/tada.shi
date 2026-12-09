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

The canonical C++ headers live in [shi](https://github.com/tadascience/shi).
Use its package staging script to prepare a release with a matching
header tree.
