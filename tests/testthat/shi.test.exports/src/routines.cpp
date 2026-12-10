#include <stdexcept>

#include <tada/shi/all>

namespace shi = tada::shi;

namespace exports
{

shi::sexp identity_sexp(shi::sexp x) noexcept { return x; }

SEXP first(SEXP x, SEXP ignored) { return x; }

void nothing() {}

void fail() { throw std::runtime_error("failure in C++"); }

// .External: any number of arguments, possibly named.
int count_args(shi::external_args args)
{
    int count = 0;
    for ([[maybe_unused]] shi::sexp value : args)
        ++count;
    return count;
}

int count_named(shi::external_args args)
{
    int count = 0;
    for (auto it = args.begin(); it != args.end(); ++it)
        if (it.tag().get() != R_NilValue)
            ++count;
    return count;
}

} // namespace exports
