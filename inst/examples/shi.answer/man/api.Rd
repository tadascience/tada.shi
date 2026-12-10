\name{api}
\alias{api}
\title{Return 42 from C++}
\description{
A collection of the generated R wrappers for the C++ functions in
\code{src/answer.cpp}. Each call in the examples returns 42.
}
\examples{
api$answer_int()
api$answer_for_vector(c(40L, 2L))

# api is an environment: attach it while a function runs to call
# several of its functions without api$
answers <- function(flag) {
  withr::local_environment(api)
  c(answer_int(), answer_double(), answer_integer(), answer_numeric(),
    answer_for_flag(flag))
}
answers(TRUE)
}
