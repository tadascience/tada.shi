local_package <- function(sources, namespace = NULL, env = parent.frame()) {
  path <- tempfile("pkg")
  dir.create(file.path(path, "src"), recursive = TRUE)
  writeLines(c(
    "Package: demo.pkg",
    "Title: Generated Registration",
    "Version: 0.0.1",
    "Authors@R: person('A', 'B', email = 'a@b.c', role = c('aut', 'cre'))",
    "Description: Exercises generated registration.",
    "License: MIT",
    "LinkingTo: tada.shi",
    "SystemRequirements: C++20"
  ), file.path(path, "DESCRIPTION"))
  writeLines(
    namespace %||% 'useDynLib(demo.pkg, .registration = TRUE, .fixes = "C_")',
    file.path(path, "NAMESPACE")
  )
  writeLines("CXX_STD = CXX20", file.path(path, "src", "Makevars"))
  for (file in names(sources)) {
    writeLines(sources[[file]], file.path(path, "src", file))
  }
  withr_defer(unlink(path, recursive = TRUE), env)
  path
}

withr_defer <- function(expr, env) {
  do.call(on.exit, list(substitute(expr), add = TRUE), envir = env)
}

`%||%` <- function(x, y) if (is.null(x)) y else x

generated <- function(path, file) {
  readLines(file.path(path, file))
}
