test_that("the shi.answer example installs and passes its tests", {
  skip_on_cran()
  example <- system.file("examples", "shi.answer", package = "tada.shi")
  skip_if(!nzchar(example), "tada.shi is not installed")

  library <- install_local_package(example)

  old <- Sys.getenv("R_LIBS", unset = NA)
  Sys.setenv(R_LIBS = paste(c(library, .libPaths()), collapse = .Platform$path.sep))
  on.exit(
    if (is.na(old)) Sys.unsetenv("R_LIBS") else Sys.setenv(R_LIBS = old),
    add = TRUE
  )

  script <- tempfile(fileext = ".R")
  writeLines(c(
    "testthat::test_dir(",
    sprintf("  %s,", deparse(file.path(example, "tests", "testthat"))),
    "  package = 'shi.answer', load_package = 'installed', stop_on_failure = TRUE",
    ")",
    "example('api', package = 'shi.answer', run.dontrun = TRUE)"
  ), script)
  result <- suppressWarnings(system2(
    file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(script)),
    stdout = TRUE, stderr = TRUE
  ))
  expect_null(attr(result, "status"), info = paste(result, collapse = "\n"))
})
