// Expose the production feature extractor to the offline trainer and evaluator.
#include "../spectrum.hpp"
#include <algorithm>
extern "C" {
void* new_spectrum() { return new vocom::Spectrum; }
void delete_spectrum(vocom::Spectrum* s) { delete s; }
void extract(vocom::Spectrum* s, const float* samples, float* features, float* power) {
    s->analyze(samples);
    for (const auto& row : s->observations) features = std::copy(row.begin(), row.end(), features);
    std::copy(s->power.begin(), s->power.end(), power);
}
}
