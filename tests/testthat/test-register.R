test_that("functions of the namespace are registered with R wrappers", {
  path <- local_package(list("code.cpp" = c(
    "#include <tada/shi/all>",
    "#include \"helpers.h\" // a local header",
    "/* namespace api { int commented(int x); } */",
    "",
    "namespace shi = tada::shi;",
    "",
    "namespace",
    "{",
    "int helper(int x) { return x; }",
    "}",
    "",
    "namespace api",
    "{",
    "using namespace tada::shi;",
    "",
    "[[nodiscard]] double total(doubles_view x, double init = 0.0)",
    "{",
    "    const char* text = \"namespace api { int fake(); }\";",
    "    return init;",
    "}",
    "",
    "int twice(int value) noexcept { return 2 * value; }",
    "void nothing(void) {}",
    "shi::sexp identity(shi::sexp, SEXP) { return {}; }",
    "auto trailing(int x) -> int { return x; }",
    "struct point { double x; int f() { return 1; } };",
    "constexpr int limit = 3;",
    "auto lambda = [](int x) { return x; };",
    "std::vector<std::pair<int, int>> pairs(const std::map<int, int>& m);",
    "int function(int in, int _x);",
    "",
    "namespace detail { int inner(int x) { return x; } }",
    "namespace { int hidden(int x) { return x; } }",
    "int after_hidden(SEXP x);",
    "}",
    "",
    "namespace other { int elsewhere(int x) { return x; } }"
  )))

  expect_message(
    files <- register_routines(path),
    NA
  )
  expect_equal(basename(files), c("shi-routines.cpp", "shi-routines.R"))
  expect_snapshot(writeLines(generated(path, "src/shi-routines.cpp")))
  expect_snapshot(writeLines(generated(path, "R/shi-routines.R")))
})

test_that("calls live in a locked environment named after the namespace", {
  path <- local_package(list("code.cpp" = c(
    "namespace api",
    "{",
    "SEXP f(SEXP x, const tada::shi::doubles_view& d);",
    "void g();",
    "}"
  )))
  register_routines(path)
  env <- new.env()
  env$C_f <- "f"
  env$C_g <- "g"
  env$.Call <- function(...) list(...)
  sys.source(file.path(path, "R", "shi-routines.R"), envir = env)
  expect_true(environmentIsLocked(env$api))
  expect_true(bindingIsLocked("f", env$api))
  expect_identical(environment(env$api$f), env)
  # No check: arguments go straight to .Call().
  expect_identical(env$api$f(1L, "a"), list("f", 1L, "a"))
  expect_identical(env$api$g(), list("g"))
  expect_null(env$api$fu)
})

test_that("functions are collected across files, generated files excluded", {
  path <- local_package(list(
    "a.cpp" = "namespace api { int a(int x) { return x; } }",
    "b.cpp" = c(
      "#include <b.h>",
      "namespace api { int a(int x); SEXP b(SEXP x) { return x; } }"
    ),
    "c.cpp" = "namespace other { int c(int x) { return x; } }"
  ))
  register_routines(path)
  # Running again must not pick up the generated file.
  register_routines(path)
  cpp <- generated(path, "src/shi-routines.cpp")
  expect_equal(grep("^#include", cpp, value = TRUE), c(
    "#include <b.h>",
    "#include <tada/shi/registration>",
    "#include <R_ext/Visibility.h>"
  ))
  expect_equal(grep("^(int|SEXP) ", cpp, value = TRUE), c(
    "int a(int x);",
    "SEXP b(SEXP x);"
  ))
  expect_false(any(grepl("\\bc\\b", cpp)))
})

test_that("a qualified namespace can be chosen and wrappers skipped", {
  path <- local_package(list("code.cpp" = c(
    "namespace demo::api { int a(int x) { return x; } }",
    "namespace demo { namespace api { int b(int x) { return x; } } }",
    "namespace api { int c(int x) { return x; } }"
  )))
  register_routines(path, namespace = "demo::api", wrappers = FALSE)
  cpp <- generated(path, "src/shi-routines.cpp")
  expect_true("namespace demo::api" %in% cpp)
  expect_true(any(grepl("&::demo::api::a>", cpp, fixed = TRUE)))
  expect_true(any(grepl("&::demo::api::b>", cpp, fixed = TRUE)))
  expect_false(any(grepl("::c>", cpp, fixed = TRUE)))
  expect_false(file.exists(file.path(path, "R", "shi-routines.R")))

  register_routines(path, namespace = "demo::api")
  expect_true(
    "api$a <- function(x) .Call(C_a, x)" %in%
      generated(path, "R/shi-routines.R")
  )

  path <- local_package(list("code.cpp" = "namespace exports { int f(int x); }"))
  register_routines(path, namespace = "exports")
  r <- generated(path, "R/shi-routines.R")
  expect_true(all(c(
    "exports <- new.env(parent = emptyenv())",
    "exports$f <- function(x) .Call(C_f, x)",
    "lockEnvironment(exports, bindings = TRUE)"
  ) %in% r))
})

test_that("an empty namespace registers no routine", {
  path <- local_package(list("code.cpp" = "int f(int x) { return x; }"))
  expect_message(register_routines(path), "No functions found in namespace api")
  expect_true(
    "    tada::shi::register_routines(dll);" %in%
      generated(path, "src/shi-routines.cpp")
  )
})

test_that("unregistrable functions are reported", {
  expect_registration_error <- function(code, message) {
    path <- local_package(list("code.cpp" = code))
    expect_error(register_routines(path), message, fixed = TRUE)
  }
  expect_registration_error(
    "namespace api { auto f(int x) { return x; } }",
    "`f` (src/code.cpp) has a deduced return type"
  )
  expect_registration_error(
    "namespace api { decltype(auto) f(int x) { return x; } }",
    "has a deduced return type"
  )
  expect_registration_error(
    "namespace api { static int f(int x) { return x; } }",
    "`f` (src/code.cpp) is static"
  )
  expect_registration_error(
    "namespace api { inline int f(int x) { return x; } }",
    "is inline"
  )
  expect_registration_error(
    "namespace api { int f(int x); double f(double x); }",
    "`f` is overloaded"
  )
  expect_registration_error(
    "namespace api { int f(int x, ...); }",
    "is variadic"
  )
  expect_registration_error(
    "extern \"C\" void R_init_demo_pkg(DllInfo* dll) {}",
    "src/code.cpp defines R_init_demo_pkg()"
  )

  path <- local_package(list(
    "code.cpp" = "namespace api { template <typename T> T f(T x) { return x; } }"
  ))
  expect_message(register_routines(path), "Skipping a template")
})

test_that("a missing useDynLib() directive is reported", {
  path <- local_package(
    list("code.cpp" = "namespace api { int f(int x) { return x; } }"),
    namespace = "useDynLib(demo.pkg, .registration = TRUE)"
  )
  expect_message(register_routines(path), ".fixes = \"C_\"", fixed = TRUE)
  expect_message(register_routines(path, wrappers = FALSE), NA)
})

test_that("generated files are only rewritten when they change", {
  path <- local_package(list("code.cpp" = "namespace api { int f(int x); }"))
  register_routines(path)
  cpp <- file.path(path, "src", "shi-routines.cpp")
  Sys.setFileTime(cpp, as.POSIXct("2000-01-01"))
  register_routines(path)
  expect_equal(format(file.mtime(cpp), "%Y"), "2000")
})
