#' Register the functions of a C++ namespace as native routines
#'
#' Scans the C++ sources of a package for functions declared directly in
#' a namespace, `api` by default, and generates the code that registers
#' them as `.Call` routines, with R functions that call them. Functions
#' need no annotation: being in the namespace is what exports them.
#'
#' Run it whenever the functions of the namespace change, and commit the
#' generated files with the rest of the package, as for roxygen2.
#' `m()` is a short alias for `register_routines()`.
#'
#' @section Generated files:
#' * `src/shi-routines.cpp` declares the functions and defines the
#'   package's `R_init_<package>()` function, which registers them with
#'   `tada::shi::register_routines()`. The package must not define its
#'   own `R_init_<package>()`. Regenerate after updating the shi headers
#'   so the generated code uses the registration descriptor they provide.
#' * `R/shi-routines.R` defines, for each function `f`, `api$f()`, an R
#'   function with the argument names of the C++ function that calls the
#'   routine through its native symbol object: just
#'   `function(...) .Call(C_f, ...)`. `api` is a locked environment named
#'   after the innermost namespace (`api` for `mypkg::api`, `exports` for
#'   `exports`), so that `api::f` in C++ is `api$f` in R. The functions do
#'   not mask others in the package, and `$` looks them up exactly, not by
#'   partial matching. Export `api` to offer `<package>::api$f()`.
#'
#'   The symbol objects, `C_f` by default, need
#'   `useDynLib(<package>, .registration = TRUE, .fixes = "C_")` in
#'   `NAMESPACE`.
#'
#' The C++ compiler, not this function, checks the signatures: their
#' arguments and results must be convertible by `tada::shi::from_r` and
#' `tada::shi::to_r`. The R functions do not check their arguments: the
#' C++ conversions do, and report a mismatch as an R error.
#'
#' @section Requirements on the functions:
#' The generated declarations live in another translation unit, so each
#' function must be declarable there:
#'
#' * It has external linkage and is not `inline`, `constexpr` or
#'   `consteval`.
#' * Its return type is written out, or given as a trailing return type:
#'   a deduced `auto` return type cannot be declared without the
#'   function's body.
#' * It is not a template, and its name is not overloaded.
#' * Every parameter has a name distinct from the function name and, when
#'   generating R wrappers, from the native symbol object's name.
#'   If a declaration and a definition use different parameter names,
#'   the R wrapper uses the names from the definition.
#' * The types of its signature are visible from the `#include` directives
#'   and the `using` declarations of its file, at file scope or directly
#'   in the namespace. Types defined in a source file cannot be used.
#'
#' Only the source files directly in `src/` are scanned. Preprocessor
#' conditionals are ignored: every `#include` is copied.
#'
#' @param path Path to the package.
#' @param namespace The C++ namespace whose functions are registered, for
#'   example `"api"` or `"mypkg::api"`. Only functions declared directly
#'   in it are registered, not those of nested namespaces, anonymous
#'   namespaces included.
#' @param wrappers Whether to generate `R/shi-routines.R`.
#' @param prefix Prefix of the native symbol objects, as given by
#'   `.fixes` in the package's `useDynLib()` directive.
#'
#' @return The paths of the generated files, invisibly.
#' @export
#' @examples
#' \dontrun{
#' # In src/code.cpp:
#' #
#' # #include <tada/shi/all>
#' #
#' # namespace api
#' # {
#' # double twice(double x) { return 2 * x; }
#' # }
#' m()
#' }
register_routines <- function(path = ".", namespace = "api", wrappers = TRUE,
                              prefix = "C_") {
  stopifnot(
    is.character(namespace), length(namespace) == 1L,
    grepl("^[A-Za-z_][A-Za-z0-9_]*(::[A-Za-z_][A-Za-z0-9_]*)*$", namespace),
    is.logical(wrappers), length(wrappers) == 1L, !is.na(wrappers),
    is.character(prefix), length(prefix) == 1L
  )
  package <- package_name(path)
  target <- strsplit(namespace, "::", fixed = TRUE)[[1]]
  init <- paste0("R_init_", gsub(".", "_", package, fixed = TRUE))

  sources <- source_files(path)
  includes <- character()
  global_usings <- character()
  usings <- character()
  routines <- list()
  for (file in sources) {
    code <- strip_comments(paste(readLines(file, warn = FALSE), collapse = "\n"))
    tokens <- tokenize(strip_preprocessor(code))
    if (init %in% tokens) {
      stop(relative(file, path), " defines ", init, "(), which ",
           "tada.shi::m() generates. Remove it.", call. = FALSE)
    }
    found <- scan_namespace(tokens, target, relative(file, path))
    if (length(found$routines) == 0L && length(found$usings) == 0L) {
      next
    }
    includes <- c(includes, include_directives(code))
    global_usings <- c(global_usings, found$global_usings)
    usings <- c(usings, found$usings)
    routines <- merge_routines(routines, found$routines)
  }
  if (length(routines) == 0L) {
    message("No functions found in namespace ", namespace, " in src/.")
  }

  if (wrappers) {
    for (routine in routines) {
      symbol <- paste0(prefix, routine$name)
      if (symbol %in% routine$arguments) {
        stop("`", routine$name, "` (", routine$file, ") has a parameter named `",
             symbol, "`, which would shadow the native symbol in R.", call. = FALSE)
      }
    }
  }

  written <- write_if_changed(
    file.path(path, "src", "shi-routines.cpp"),
    generate_cpp(routines, target, init, unique(includes),
                 unique(global_usings), unique(usings), registration_descriptor())
  )
  if (wrappers) {
    dir.create(file.path(path, "R"), showWarnings = FALSE)
    written <- c(written, write_if_changed(
      file.path(path, "R", "shi-routines.R"),
      generate_r(routines, prefix, namespace)
    ))
    check_use_dyn_lib(path, package, prefix)
  }
  invisible(written)
}

#' @rdname register_routines
#' @export
m <- register_routines

generated_header <- "Generated by tada.shi::m(): do not edit by hand."

package_name <- function(path) {
  description <- file.path(path, "DESCRIPTION")
  if (!file.exists(description)) {
    stop("No DESCRIPTION file in ", path, ".", call. = FALSE)
  }
  unname(read.dcf(description, fields = "Package")[1, 1])
}

source_files <- function(path) {
  files <- list.files(file.path(path, "src"), pattern = "[.](cpp|cc|cxx)$",
                      full.names = TRUE)
  headers <- paste("//", c(
    generated_header,
    "Generated by tada.shi::register_routines(): do not edit by hand.",
    "Generated by shi generate-r-bindings: do not edit by hand.",
    "Generated by shi generate: do not edit by hand."
  ))
  generated <- vapply(files, function(file) {
    any(readLines(file, n = 1L, warn = FALSE) %in% headers)
  }, logical(1))
  sort(files[!generated])
}

relative <- function(file, path) {
  file.path(basename(dirname(file)), basename(file))
}

# Lexing ------------------------------------------------------------------

# Comments become blanks that keep line breaks. String and character
# literals, raw strings included, are kept verbatim: matching them stops
# comment markers inside them from being taken as comments.
strip_comments <- function(code) {
  pattern <- paste(
    '(?:u8|u|U|L)?R"([^()\\\\\\s]{0,16})\\((?s:.*?)\\)\\1"',
    '"(?:[^"\\\\\\n]|\\\\.)*"',
    "'(?:[^'\\\\\\n]|\\\\.)*'",
    "//[^\\n]*",
    "/\\*(?s:.*?)\\*/",
    sep = "|"
  )
  matches <- gregexpr(pattern, code, perl = TRUE)
  regmatches(code, matches) <- list(vapply(
    regmatches(code, matches)[[1]],
    function(match) {
      if (startsWith(match, "/")) gsub("[^\n]", " ", match) else match
    },
    character(1),
    USE.NAMES = FALSE
  ))
  code
}

include_directives <- function(code) {
  lines <- strsplit(code, "\n", fixed = TRUE)[[1]]
  lines <- lines[grepl("^\\s*#\\s*include\\b", lines)]
  sub("^\\s*#\\s*include\\s*", "#include ", trimws(lines, "right"))
}

# Removes preprocessor directives, continuation lines included, then
# replaces literals by an empty string token.
strip_preprocessor <- function(code) {
  code <- gsub("\\\\\n", " ", code)
  lines <- strsplit(code, "\n", fixed = TRUE)[[1]]
  code <- paste(lines[!grepl("^\\s*#", lines)], collapse = "\n")
  pattern <- paste(
    '(?:u8|u|U|L)?R"([^()\\\\\\s]{0,16})\\((?s:.*?)\\)\\1"',
    '(?:u8|u|U|L)?"(?:[^"\\\\\\n]|\\\\.)*"',
    "(?:u8|u|U|L)?'(?:[^'\\\\\\n]|\\\\.)*'",
    sep = "|"
  )
  gsub(pattern, ' "" ', code, perl = TRUE)
}

tokenize <- function(code) {
  pattern <- '""|[A-Za-z_][A-Za-z0-9_]*|[0-9][0-9A-Za-z_.]*|::|->|\\.\\.\\.|\\S'
  regmatches(code, gregexpr(pattern, code, perl = TRUE))[[1]]
}

is_identifier <- function(token) {
  grepl("^[A-Za-z_][A-Za-z0-9_]*$", token)
}

join_tokens <- function(tokens) {
  text <- paste(tokens, collapse = " ")
  text <- gsub(" ?:: ?", "::", text)
  text <- gsub(" ,", ",", text, fixed = TRUE)
  text <- gsub("( ", "(", text, fixed = TRUE)
  text <- gsub(" )", ")", text, fixed = TRUE)
  text <- gsub("([A-Za-z0-9_]) <", "\\1<", text)
  text <- gsub("< ", "<", text, fixed = TRUE)
  text <- gsub(" >", ">", text, fixed = TRUE)
  text <- gsub(" ([&*]+)", "\\1", text)
  text <- gsub("([A-Za-z0-9_>]) \\(", "\\1(", text)
  text
}

# Index of the token closing the bracket opened at tokens[open].
closing <- function(tokens, open) {
  pair <- c("(" = ")", "{" = "}", "[" = "]")[[tokens[open]]]
  depth <- 0L
  for (i in seq.int(open, length(tokens))) {
    if (tokens[i] == tokens[open]) {
      depth <- depth + 1L
    } else if (tokens[i] == pair) {
      depth <- depth - 1L
      if (depth == 0L) {
        return(i)
      }
    }
  }
  stop("Unbalanced '", tokens[open], "' in C++ source.", call. = FALSE)
}

# Scanning ----------------------------------------------------------------

# Walks the declarations at namespace scope. Collects the functions
# declared directly in the target namespace, the using declarations and
# directives there, and those at file scope.
scan_namespace <- function(tokens, target, file) {
  routines <- list()
  usings <- character()
  global_usings <- character()
  scopes <- list()
  path <- character()
  statement <- character()
  parens <- 0L
  i <- 1L
  n <- length(tokens)
  while (i <= n) {
    token <- tokens[i]
    if (token %in% c("(", "[")) {
      parens <- parens + 1L
    } else if (token %in% c(")", "]")) {
      parens <- parens - 1L
    }
    if (parens > 0L || !token %in% c("{", "}", ";")) {
      statement <- c(statement, token)
      i <- i + 1L
      next
    }

    in_target <- identical(path, target)
    if (token == "{") {
      if (is_namespace_definition(statement)) {
        scopes <- c(scopes, list(path))
        path <- c(path, namespace_path(statement))
      } else if (is_linkage_specification(statement)) {
        scopes <- c(scopes, list(path))
      } else {
        if (in_target) {
          routines <- add_routine(routines, statement, file, definition = TRUE)
        }
        end <- closing(tokens, i)
        # Brace initialisation of a variable continues to the semicolon.
        if (!is_function_body(statement)) {
          statement <- c(statement, tokens[i:end])
          i <- end + 1L
          next
        }
        i <- end
      }
    } else if (token == "}") {
      if (length(scopes) > 0L) {
        path <- scopes[[length(scopes)]]
        scopes <- scopes[-length(scopes)]
      }
    } else if (length(statement) > 0L) {
      is_using <- statement[1] == "using" ||
        (statement[1] == "namespace" && "=" %in% statement)
      if (is_using && in_target) {
        usings <- c(usings, paste0(join_tokens(statement), ";"))
      } else if (is_using && length(path) == 0L) {
        global_usings <- c(global_usings, paste0(join_tokens(statement), ";"))
      } else if (in_target) {
        routines <- add_routine(routines, statement, file)
      }
    }
    statement <- character()
    i <- i + 1L
  }
  list(routines = routines, usings = usings, global_usings = global_usings)
}

is_namespace_definition <- function(statement) {
  statement <- setdiff(statement, "inline")
  length(statement) >= 1L && statement[1] == "namespace" && !"=" %in% statement
}

namespace_path <- function(statement) {
  names <- setdiff(statement[-1], c("inline", "::"))
  if (length(names) == 0L) "(anonymous)" else names
}

is_linkage_specification <- function(statement) {
  identical(statement, c("extern", '""'))
}

# A function body follows a parameter list, unlike a brace initialiser.
is_function_body <- function(statement) {
  depth <- cumsum((statement %in% c("(", "[")) - (statement %in% c(")", "]")))
  !any(statement == "=" & depth == 0L) && ")" %in% statement
}

add_routine <- function(routines, statement, file, definition = FALSE) {
  routine <- parse_function(statement, file, definition)
  if (is.null(routine)) routines else merge_routines(routines, list(routine))
}

merge_routines <- function(routines, new) {
  for (routine in new) {
    old <- routines[[routine$name]]
    if (is.null(old)) {
      routines[[routine$name]] <- routine
    } else if (!identical(old$parameter_types, routine$parameter_types)) {
      stop("`", routine$name, "` is overloaded (", old$file, ", ",
           routine$file, "). Registered functions need distinct names.",
           call. = FALSE)
    } else if (routine$definition && !old$definition) {
      routines[[routine$name]] <- routine
    }
  }
  routines
}

fundamental <- c(
  "void", "bool", "char", "char8_t", "char16_t", "char32_t", "wchar_t",
  "short", "int", "long", "signed", "unsigned", "float", "double", "auto",
  "const", "volatile"
)

# Parses a declaration at namespace scope. Returns NULL when it does not
# declare a function, and fails for a function that cannot be registered.
parse_function <- function(statement, file, definition) {
  statement <- strip_attributes(statement)
  if (length(statement) == 0L) {
    return(NULL)
  }
  if (statement[1] == "template") {
    message("Skipping a template in ", file, ": templates cannot be registered.")
    return(NULL)
  }
  if (statement[1] %in% c("typedef", "using", "struct", "class", "union",
                          "enum", "static_assert", "namespace", "friend",
                          "concept")) {
    return(NULL)
  }
  if (identical(statement[1:2], c("extern", '""'))) {
    message("Skipping a declaration with a language linkage in ", file, ".")
    return(NULL)
  }

  # The parameter list is the first parenthesis outside template arguments.
  angles <- 0L
  open <- NA_integer_
  i <- 0L
  while (i < length(statement)) {
    i <- i + 1L
    token <- statement[i]
    if (token == "(" && i > 1L && statement[i - 1L] == "decltype") {
      i <- closing(statement, i)
    } else if (token == "<") {
      angles <- angles + 1L
    } else if (token == ">") {
      angles <- angles - 1L
    } else if (angles == 0L && token == "=") {
      return(NULL)
    } else if (angles == 0L && token == "(") {
      open <- i
      break
    }
  }
  if (is.na(open) || open < 2L) {
    return(NULL)
  }
  name <- statement[open - 1L]
  if (!is_identifier(name) || name %in% c(fundamental, "operator", "decltype") ||
      (open > 2L && statement[open - 2L] %in% c("::", "operator"))) {
    return(NULL)
  }
  close <- closing(statement, open)
  prefix <- statement[seq_len(open - 2L)]
  suffix <- statement[-seq_len(close)]
  if ("=" %in% suffix) {
    return(NULL)
  }
  parameters <- split_parameters(statement[seq.int(open + 1L, length.out = close - open - 1L)])
  if (any(vapply(parameters, function(p) grepl("^[0-9\"]", p[1]), logical(1)))) {
    return(NULL)
  }

  where <- paste0("`", name, "` (", file, ")")
  storage <- intersect(prefix, c("static", "inline", "constexpr", "consteval"))
  if (length(storage) > 0L) {
    stop(where, " is ", storage[1], ". Registered functions must have ",
         "external linkage and not be inline, constexpr or consteval.",
         call. = FALSE)
  }
  result <- setdiff(prefix, c("extern", "constinit"))
  deduced <- identical(result, "auto") ||
    identical(result, c("decltype", "(", "auto", ")"))
  if (deduced && !"->" %in% suffix) {
    stop(where, " has a deduced return type. Write the return type, or a ",
         "trailing return type: the generated declaration cannot deduce it.",
         call. = FALSE)
  }
  if (any(vapply(parameters, identical, logical(1), "..."))) {
    stop(where, " is variadic and cannot be registered.", call. = FALSE)
  }
  if (length(parameters) == 1L && identical(parameters[[1]], "void")) {
    parameters <- list()
  }

  arguments <- vapply(parameters, parameter_name, character(1))
  if (anyNA(arguments)) {
    stop(where, " must name every parameter.", call. = FALSE)
  }
  if (name %in% arguments) {
    stop(where, " has a parameter with the same name as the function.", call. = FALSE)
  }
  parameter_types <- lapply(parameters, function(parameter) parameter[-length(parameter)])
  declaration <- paste0(
    join_tokens(c(prefix, name)), "(",
    paste(vapply(parameters, join_tokens, character(1)), collapse = ", "),
    ")",
    if (length(suffix) > 0L) paste0(" ", join_tokens(suffix)),
    ";"
  )
  list(name = name, declaration = declaration, arguments = arguments,
       parameter_types = parameter_types, file = file, definition = definition)
}

strip_attributes <- function(statement) {
  repeat {
    start <- which(statement == "[" & c(statement[-1], "") == "[")
    if (length(start) == 0L) {
      return(statement)
    }
    end <- closing(statement, start[1])
    statement <- statement[-seq.int(start[1], end)]
  }
}

# Find a template-id in a default expression without treating an unmatched
# comparison operator as the start of a template argument list.
template_end <- function(tokens, open) {
  if (open == 1L || !is_identifier(tokens[open - 1L])) {
    return(NA_integer_)
  }
  depth <- 1L
  i <- open + 1L
  while (i <= length(tokens)) {
    token <- tokens[i]
    if (token %in% c("(", "[", "{")) {
      i <- closing(tokens, i)
    } else if (token %in% c(")", "]", "}")) {
      break
    } else if (token == "<") {
      depth <- depth + 1L
    } else if (token == ">") {
      depth <- depth - 1L
      if (depth == 0L) {
        next_token <- tokens[i + 1L]
        if (is.na(next_token) || !grepl("^[A-Za-z_0-9\"]", next_token)) {
          return(i)
        }
        break
      }
    }
    i <- i + 1L
  }
  NA_integer_
}

# Splits a parameter list at its top-level commas, dropping defaults.
split_parameters <- function(tokens) {
  parameters <- list()
  start <- 1L
  end <- NA_integer_
  angles <- 0L
  i <- 1L
  while (i <= length(tokens)) {
    token <- tokens[i]
    if (token %in% c("(", "[", "{")) {
      i <- closing(tokens, i)
    } else if (is.na(end) && token == "<") {
      angles <- angles + 1L
    } else if (is.na(end) && token == ">") {
      angles <- angles - 1L
    } else if (!is.na(end) && token == "<") {
      close <- template_end(tokens, i)
      if (!is.na(close)) {
        i <- close
      }
    } else if (angles == 0L && token == ",") {
      last <- if (is.na(end)) i - 1L else end
      parameters <- c(parameters, list(tokens[seq.int(start, last)]))
      start <- i + 1L
      end <- NA_integer_
    } else if (angles == 0L && is.na(end) && token == "=") {
      end <- i - 1L
    }
    i <- i + 1L
  }
  if (start <= length(tokens)) {
    last <- if (is.na(end)) length(tokens) else end
    parameters <- c(parameters, list(tokens[seq.int(start, last)]))
  }
  parameters
}

parameter_name <- function(parameter) {
  last <- parameter[length(parameter)]
  type <- parameter[-length(parameter)]
  named <- is_identifier(last) && !last %in% fundamental &&
    length(setdiff(type, c("const", "volatile"))) > 0L &&
    !type[length(type)] %in% c("::", "struct", "class", "enum")
  if (named) last else NA_character_
}

# Generation --------------------------------------------------------------

registration_descriptor <- function(header = system.file(
    "include", "tada", "shi", "registration", package = "tada.shi", mustWork = TRUE)) {
  if (any(grepl("\\bdot_call[[:space:]]*\\{", readLines(header, warn = FALSE)))) {
    "dot_call"
  } else {
    "call"
  }
}

generate_cpp <- function(routines, target, init, includes, global_usings,
                         usings, descriptor) {
  includes <- unique(c(includes, "#include <tada/shi/registration>",
                       "#include <R_ext/Visibility.h>"))
  namespace <- paste(target, collapse = "::")
  calls <- vapply(routines, function(routine) {
    paste0("tada::shi::", descriptor, "<\"", routine$name, "\", &::", namespace, "::",
           routine$name, ">")
  }, character(1), USE.NAMES = FALSE)
  c(
    paste("//", generated_header),
    "",
    includes,
    "",
    if (length(global_usings) > 0L) c(global_usings, ""),
    paste0("namespace ", namespace),
    "{",
    "",
    usings,
    if (length(usings) > 0L) "",
    vapply(routines, `[[`, character(1), "declaration", USE.NAMES = FALSE),
    "",
    paste0("} // namespace ", namespace),
    "",
    paste0("extern \"C\" attribute_visible void ", init, "(DllInfo* dll)"),
    "{",
    if (length(calls) == 0L) {
      "    tada::shi::register_routines(dll);"
    } else {
      c("    tada::shi::register_routines(dll,",
        paste0("        ", calls, c(rep(",", length(calls) - 1L), ");")))
    },
    "}"
  )
}

r_reserved <- c(
  "if", "else", "repeat", "while", "function", "for", "next", "break",
  "TRUE", "FALSE", "NULL", "Inf", "NaN", "NA", "NA_integer_", "NA_real_",
  "NA_character_", "NA_complex_", "in"
)

r_name <- function(name) {
  syntactic <- grepl("^([A-Za-z]|[.][A-Za-z._]|[.]$)[A-Za-z0-9._]*$", name) &&
    !name %in% r_reserved
  if (syntactic) name else paste0("`", name, "`")
}

generate_r <- function(routines, prefix, namespace) {
  # Named after the innermost namespace: api::f in C++ is api$f in R.
  api <- r_name(sub("^.*::", "", namespace))
  definitions <- vapply(routines, function(routine) {
    arguments <- vapply(routine$arguments, r_name, character(1))
    paste0(
      api, "$", r_name(routine$name), " <- function(",
      paste(arguments, collapse = ", "), ") .Call(",
      r_name(paste0(prefix, routine$name)),
      paste0(", ", arguments, collapse = "")[length(arguments) > 0L], ")"
    )
  }, character(1), USE.NAMES = FALSE)
  c(
    paste("#", generated_header),
    "",
    paste0("# Calls to the routines of the C++ namespace ", namespace, "."),
    paste0(api, " <- new.env(parent = emptyenv())"),
    definitions,
    paste0("lockEnvironment(", api, ", bindings = TRUE)")
  )
}

write_if_changed <- function(file, lines) {
  if (!file.exists(file) || !identical(readLines(file, warn = FALSE), lines)) {
    writeLines(lines, file)
  }
  file
}

check_use_dyn_lib <- function(path, package, prefix) {
  namespace <- file.path(path, "NAMESPACE")
  text <- if (file.exists(namespace)) readLines(namespace, warn = FALSE) else ""
  directive <- grep("useDynLib", text, value = TRUE, fixed = TRUE)
  fixes <- paste0(".fixes\\s*=\\s*[\"']", gsub(".", "[.]", prefix, fixed = TRUE),
                  "[\"']")
  ok <- any(grepl(".registration\\s*=\\s*TRUE", directive) &
              grepl(fixes, directive))
  if (!ok) {
    message(
      "The generated R functions need this directive in NAMESPACE:\n",
      "useDynLib(", package, ", .registration = TRUE, .fixes = \"", prefix,
      "\")"
    )
  }
}
