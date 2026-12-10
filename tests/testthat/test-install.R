test_that("a package with a generated registration installs and runs", {
  skip_on_cran()
  installed <- find.package("tada.shi", quiet = TRUE)
  skip_if(
    length(installed) == 0L ||
      !file.exists(file.path(installed, "include", "tada", "shi", "registration")),
    "tada.shi is not installed"
  )

  path <- local_package(list(
    "first.cpp" = c(
      "#include <stdexcept>",
      "#include <tada/shi/sexp>",
      "",
      "namespace api",
      "{",
      "tada::shi::sexp identity(tada::shi::sexp value) noexcept { return value; }",
      "SEXP first(SEXP value, SEXP ignored) { return value; }",
      "void fail() { throw std::runtime_error(\"failed in C++\"); }",
      "}"
    ),
    "second.cpp" = c(
      "#include <Rinternals.h>",
      "",
      "namespace api",
      "{",
      "SEXP nothing() { return R_NilValue; }",
      "}"
    )
  ))
  library <- tempfile("lib")
  dir.create(library)
  on.exit(unlink(library, recursive = TRUE), add = TRUE)
  old <- Sys.getenv("R_LIBS", unset = NA)
  Sys.setenv(R_LIBS = paste(c(library, .libPaths()), collapse = .Platform$path.sep))
  on.exit(
    if (is.na(old)) Sys.unsetenv("R_LIBS") else Sys.setenv(R_LIBS = old),
    add = TRUE
  )

  rscript <- file.path(R.home("bin"), "Rscript")
  launcher <- file.path(installed, "exec", "generate.R")
  output <- system2(
    rscript, c("--vanilla", shQuote(launcher), shQuote(path)),
    stdout = TRUE, stderr = TRUE
  )
  expect_null(attr(output, "status"), info = paste(output, collapse = "\n"))

  r <- file.path(R.home("bin"), "R")
  output <- suppressWarnings(system2(
    r, c("CMD", "INSTALL", "--no-test-load", paste0("--library=", shQuote(library)),
         shQuote(path)),
    stdout = TRUE, stderr = TRUE
  ))
  expect_null(attr(output, "status"), info = paste(output, collapse = "\n"))

  script <- tempfile(fileext = ".R")
  writeLines(c(
    "ns <- asNamespace('demo.pkg')",
    "value <- list(a = 1L)",
    "stopifnot(",
    "  environmentIsLocked(ns$api),",
    "  identical(ns$api$identity(value), value),",
    "  identical(ns$api$first(value, NULL), value),",
    "  is.null(ns$api$nothing()),",
    "  identical(names(formals(ns$api$first)), c('value', 'ignored')),",
    "  identical(conditionMessage(tryCatch(ns$api$fail(), error = identity)),",
    "            'failed in C++')",
    ")",
    "cat('ok')"
  ), script)
  result <- suppressWarnings(system2(
    rscript, c("--vanilla", shQuote(script)),
    stdout = TRUE, stderr = TRUE
  ))
  expect_equal(result, "ok", info = paste(result, collapse = "\n"))
})
