#include <array>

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

int answer_for_flag([[maybe_unused]] shi::logical flag)
{
    return 42;
}

std::array<int, 1> answer_vector()
{
    return {42};
}

int answer_for_vector([[maybe_unused]] shi::integers_view values)
{
    return 42;
}

} // namespace api
