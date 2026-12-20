#pragma once

#include "spectrum.hpp"

#include <memory>
#include <string>

namespace vocom {

// Construct, use, and destroy on the same worker thread. Each hop contains
// 480 mono floating-point samples at 48 kHz. The overlap adds one hop of delay.
class Denoiser {
public:
    Denoiser();
    ~Denoiser();
    Denoiser(const Denoiser&) = delete;
    Denoiser& operator=(const Denoiser&) = delete;

    std::string gpuName() const;
    // Echo gains come from an EchoCanceller that produced this input block.
    void process(const float* input, float* output, float strength, const Gains* echo = nullptr);

private:
    struct Impl;
    std::unique_ptr<Impl> impl;
};

}
