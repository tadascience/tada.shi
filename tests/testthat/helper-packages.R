# Installs a source package into a new temporary library with R CMD
# INSTALL, against the installed tada.shi, and returns the library. The
# sources are copied first so that the build leaves the tests untouched.
install_local_package <- function(path) {
  stage <- tempfile("stage")
  library <- tempfile("lib")
  dir.create(stage)
  dir.create(library)
  stopifnot(file.copy(path, stage, recursive = TRUE))

  old <- Sys.getenv("R_LIBS", unset = NA)
  Sys.setenv(R_LIBS = paste(c(library, .libPaths()), collapse = .Platform$path.sep))
  on.exit(
    if (is.na(old)) Sys.unsetenv("R_LIBS") else Sys.setenv(R_LIBS = old),
    add = TRUE
  )
  output <- suppressWarnings(system2(
    file.path(R.home("bin"), "R"),
    c("CMD", "INSTALL", paste0("--library=", shQuote(library)),
      shQuote(file.path(stage, basename(path)))),
    stdout = TRUE, stderr = TRUE
  ))
  if (!is.null(attr(output, "status"))) {
    stop("Installing ", basename(path), " failed:\n",
         paste(output, collapse = "\n"), call. = FALSE)
  }
  library
}

installed <- new.env(parent = emptyenv())

# The test packages in tests/testthat, named by the C++ namespace their
# functions live in. shi.test.exports names it with Config/tada.shi/namespace.
shi_test_packages <- c(api = "shi.test", exports = "shi.test.exports")

# The environment of R functions of a test package, installed and loaded
# once per test run. Compiling it takes a while, so the tests that use it
# skip on CRAN.
shi_test_api <- function(package = "shi.test") {
  skip_on_cran()
  if (is.null(installed[[package]])) {
    library <- install_local_package(test_path(package))
    loadNamespace(package, lib.loc = library)
    namespace <- names(shi_test_packages)[shi_test_packages == package]
    installed[[package]] <- getExportedValue(package, namespace)
  }
  installed[[package]]
}
