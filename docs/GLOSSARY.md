# Glossary

- **GGUF:** File format used by llama.cpp and related tooling to package model tensors and metadata.
- **Q4_K_M:** A llama.cpp/GGUF quantization label for a mixed tensor quantization scheme; verify the exact implementation/version and artifact metadata.
- **Quantization:** Representing numerical values with reduced precision or a compact code to lower storage and often computation cost, with possible quality effects.
- **Calibration data:** Data used to estimate parameters or scales for a compression/transformation procedure; keep separate from evaluation data.
- **Inference:** Running a trained model to produce outputs.
- **Prompt processing (prefill):** Processing supplied input tokens before autoregressive output generation.
- **Generation (decode):** Producing output tokens sequentially.
- **Time to first token:** Elapsed time from request start to first generated token; define inclusion of model load and prompt processing.
- **Peak process memory:** Maximum memory attributed to the inference process under a stated measurement method; do not conflate with model file size or device physical RAM.
- **Tokens/s:** Throughput in tokens per second. Specify prompt-processing or generated tokens and measurement window.
- **Capability retention:** A relative score ratio between compressed and reference models under a controlled evaluation; it is not universal equivalence.
- **Offline inference:** Inference that succeeds with network access unavailable and has no required remote component.
- **Immutable revision:** A commit hash or other fixed version identifier, rather than a mutable branch/tag alone.
