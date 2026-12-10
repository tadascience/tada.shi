#!/usr/bin/env Rscript

args <- commandArgs(trailingOnly = TRUE)
usage <- "Usage: Rscript generate.R [PACKAGE_DIR]"

if (length(args) == 1L && args %in% c("-h", "--help")) {
  cat(usage, "\n", sep = "")
} else {
  if (length(args) > 1L) {
    stop(usage, call. = FALSE)
  }
  path <- if (length(args) == 0L) "." else args[[1L]]
  tada.shi::register_routines(path)
}
