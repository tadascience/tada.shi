#include <algorithm>
#include <cstddef>
#include <numeric>
#include <ranges>

#include <tada/shi/all>

namespace shi = tada::shi;

namespace exports
{

shi::numeric sum_doubles(shi::doubles_view x)
{
    return std::accumulate(x.begin(), x.end(), shi::numeric{0.0});
}

shi::integer sum_integers(shi::integers_view x)
{
    return std::accumulate(x.begin(), x.end(), shi::integer{0});
}

// NA is not positive: R's comparison gives NA, which is not TRUE.
int count_positive(shi::integers_view x)
{
    return static_cast<int>(
        std::ranges::count_if(x, [](shi::integer value) { return (value > 0).is_true(); }));
}

shi::logical any_true(shi::logicals_view x)
{
    return std::accumulate(x.begin(), x.end(), shi::logical{false},
                           [](shi::logical a, shi::logical b) { return a | b; });
}

int sum_raws(shi::raws_view x)
{
    int total = 0;
    for (std::byte value : x)
        total += std::to_integer<int>(value);
    return total;
}

shi::integer element(shi::integers_view x, int i) { return x.at(i); }

// Range results: a view argument is copied into a new vector.
shi::integers_view copy_integers(shi::integers_view x) { return x; }

std::ranges::reverse_view<shi::integers_view> reversed(shi::integers_view x)
{
    return std::ranges::reverse_view<shi::integers_view>{x};
}

bool has_span(shi::doubles_view x) { return x.span().has_value(); }

// Whether R holds the vector's data in memory, for example after an ALTREP
// compact sequence was materialized.
bool has_data_pointer(SEXP x) { return DATAPTR_OR_NULL(x) != nullptr; }

} // namespace exports
