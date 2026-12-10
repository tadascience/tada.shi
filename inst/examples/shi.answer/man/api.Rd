\name{api}
\alias{api}
\title{Return 42 from C++}
\description{
A collection of the generated R wrappers for the C++ functions in
\code{src/answer.cpp}. The examples below each return 42.
}
\examples{
api$answer_int()
api$answer_double()
api$answer_integer()
api$answer_numeric()
api$answer_for_flag(TRUE)
api$answer_for_vector(c(40L, 2L))
}
