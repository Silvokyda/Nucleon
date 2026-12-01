# NUC-002 research notes

## Evidence labels

- **Published specification:** repository/configuration facts at the pinned Hugging Face revision.
- **Theoretical calculation:** parameter formulas evaluated from published dimensions and explicitly stated assumptions.
- **Measured finding:** value captured by an executed Colab run with hardware/runtime, configuration, and artifact provenance recorded.
- **Hypothesis:** a proposed compression or architecture question for subsequent experiments.
- **Unverified assumption:** implementation interpretation not confirmed from exact tensor data or source code.

## Initialization record

- **Date:** 2026-12-01 (Africa/Nairobi).
- **Model:** `Qwen/Qwen3-0.6B`, revision `c1899de289a04d12100db370d81485cdf75e47ca`.
- **Checkpoint:** `model.safetensors`; published size 1,503,300,328 bytes; published SHA-256 `f47f71177f32bcd101b7573ec9171e6a57f4f4d31148d38e382306f42996874b`.
- **Declared license:** Apache-2.0 in the pinned repository metadata; license text still governs use.
- **Independent metadata check:** Hugging Face pinned revision page was inspected on 2026-12-01; it displayed the pinned abbreviated commit, Apache-2.0, and the Safetensors file. The notebook independently requests pinned config, file metadata and model tags, and asserts size/hash.
- **Notebook starting state:** metadata/config fetch and download toggle existed. Its prior tensor inspection only listed shapes/dtypes and its distribution scan computed basic moments plus one global sample histogram. It did not implement stages C–F. Existing implementation was replaced with the full staged Colab workflow; no local model or ML framework was acquired.
- **NUC-001 relation:** NUC-001 was reported executed and committed as `67991a4`; its run contains measurement gaps, including CLI exit codes, per-profile peak memory, exact TTFT, energy/thermal metrics, and request-level network observation. NUC-002 does not alter its raw results and makes no capability-retention claim.

## Open questions for measured Colab runs

1. Do checkpoint tensor dtypes and shapes reconcile to the theoretical parameter formula? Report all unexplained difference.
2. How much serialized file size is attributable to tensor payload bytes versus the remaining format/header bytes? Do not attribute the difference without direct evidence.
3. Which components dominate stored elements and bytes?
4. How do exact zero/near-zero rates and sampled distribution summaries vary by tensor/layer?
5. How do bounded-sample codecs compare in ratio and runtime, and does optional streaming whole-file compression reconstruct byte-identically?
6. What approximate spectral patterns appear in selected matrices under the documented randomized method?

No Colab measurement has been run as part of initializing this experiment. Populate run findings only from archived outputs and provenance.
