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

## Reviewed measured run

- **Run:** `20261201T120938Z`; original checkpoint acquired and hash-verified inside Colab.
- **Archive:** `results/run-20261201T120938Z/`; import manifest confirms all provenance-declared output hashes. See the run's review note for the archive digest and measurement caveats.
- **Measured inventory:** 311 stored tensors, all BF16, 751,632,384 serialized elements. Config-based embedding-tie deduplication gives 596,049,920 parameters. Exact full-tensor equality for `model.embed_tokens.weight` and `lm_head.weight` was not tested.
- **Count reconciliation:** config-only theoretical unique count was 596,042,752. Inventory includes 56 Q/K norm vectors, 128 elements each, totaling 7,168 additional elements (28 × (128 + 128)); those terms were omitted from the original theoretical formula.
- **Weight scan:** 0 exact zeros and 0 nonfinite values. Parameter-weighted `|w| <= 0.001` rate is 3.2049%. Parameter-weighted per-tensor exact BF16 bit-pattern entropy is 10.5464 bits/scalar. This is descriptive encoding entropy, not semantic information.
- **Sample compression:** 311 bounded samples per codec (933 total; up to 256 KiB from each tensor). Aggregate sample byte reductions: DEFLATE-6 20.2087%, GZIP-6 20.2015%, Zstandard-3 21.4251%. All 933 reconstruction SHA-256 comparisons passed. These are sample-only results; full-checkpoint compression was not performed.
- **Matrix analysis:** 24 rows from randomized range-finder/projected-SVD analyses of six representative matrices across layers 0, 14, and 27. Rank-64 relative Frobenius errors range 90.5438%–95.3127%. No full SVD or weight replacement was performed.
- **Interpretation:** no inference, capability benchmark, or intelligence-retention measurement was performed. These findings do not establish safe pruning, model equivalence, or reduced inference memory/compute.

## Remaining questions

1. Are the embedding and output-head tensors exactly equal across every stored BF16 element? Their recorded statistics and bounded compression-sample hashes match, but full-tensor equality is unverified.
2. How do full-checkpoint DEFLATE, GZIP, and Zstandard compression compare under explicit Colab resource gates and byte-identical reconstruction checks?
3. Can lossless BF16 byte-plane entropy coding improve end-to-end file compression after encoder metadata and runtime cost are included?
4. How does lossless compression perform on the existing NUC-001 Q4_K_M GGUF artifact?

These are proposed follow-up experiments only. No additional large experiment has been run.
