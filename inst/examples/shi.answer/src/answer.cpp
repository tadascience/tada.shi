#include <numeric>
#include <stdexcept>

#include <tada/shi/all>

namespace shi = tada::shi;

namespace api
{

int answer_int()
{
    return 42;
}

double answer_double()
{
    return 42.0;
}

shi::integer answer_integer()
{
    return shi::integer{42};
}

shi::numeric answer_numeric()
{
    return shi::numeric{42.0};
}

int answer_for_flag(shi::logical flag)
{
    if (!flag.is_true())
    {
        throw std::invalid_argument("flag must be TRUE");
    }
    return 42;
}

shi::integer answer_for_vector(shi::vector_view<shi::integer> values)
{
    return std::accumulate(values.begin(), values.end(), shi::integer{0});
}

} // namespace api
