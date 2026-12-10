#include <tada/shi/all>

namespace shi = tada::shi;

namespace exports
{

double identity_double(double x) { return x; }
int identity_int(int x) { return x; }
bool identity_bool(bool x) { return x; }
shi::logical identity_logical(shi::logical x) { return x; }
shi::integer identity_integer(shi::integer x) { return x; }
shi::numeric identity_numeric(shi::numeric x) { return x; }

shi::logical logical_and(shi::logical x, shi::logical y) { return x & y; }
shi::logical logical_or(shi::logical x, shi::logical y) { return x | y; }
shi::logical logical_not(shi::logical x) { return !x; }

shi::integer integer_add(shi::integer x, shi::integer y) { return x + y; }
shi::integer integer_multiply(shi::integer x, shi::integer y) { return x * y; }
shi::numeric numeric_divide(shi::numeric x, shi::numeric y) { return x / y; }

// 0 for a number, 1 for NA, 2 for a NaN that is not NA.
int numeric_kind(shi::numeric x) { return x.is_na() ? 1 : x.is_nan() ? 2 : 0; }

} // namespace exports
