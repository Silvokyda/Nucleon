# Decision log

Record durable decisions with date, context, alternatives, evidence, and revisit conditions. Provisional choices remain provisional until a result supports keeping them.

## 2026-11-30 — Establish a small CPU-only baseline

- **Decision:** Start NUC-001 with Qwen3-0.6B, GGUF Q4_K_M, llama.cpp precompiled Windows CPU binaries, 2048 context, and 4 threads as configurable candidates.
- **Context:** The laptop has no high-performance dedicated GPU and only about 3.59 GB free on C: at initialization. Avoiding compilation and large installations is appropriate; no artifact is downloaded in initialization.
- **Evidence:** These are project-provided starting choices, not locally verified artifact facts or performance results. The configured model repository, revision, license, exact size, and hash remain to be selected and recorded.
- **Revisit when:** Disk headroom is confirmed, exact candidate licensing/provenance is verified, and baseline performance/memory/quality evidence exists.

## 2026-11-30 — Do not assign a repository license

- **Decision:** No Nucleon open-source license is added.
- **Context:** Owner approval is explicitly required.
- **Revisit when:** The owner chooses a license after reviewing project and third-party obligations.

## 2026-11-30 — Pin llama.cpp b12774 for the experimental baseline

- **Decision:** Use `llama-b12774-bin-win-cpu-x64.zip` as NUC-001's experimental Windows x64 CPU runtime. The owner explicitly accepted its prerelease status for this controlled research run.
- **Evidence:** The latest stable v1.1.0 tag did not expose a Windows x64 CPU binary asset; b12774 publishes the required CPU archive and SHA-256. Full provenance is recorded in `experiments/NUC-001/artifact-manifest.json`.
- **Constraint:** This selection approval does not authorize download. Acquisition remains blocked until C: has at least 10 GB free and separate download approval is obtained.
- **Revisit when:** A stable Windows CPU binary is available or NUC-001 establishes a reason to pin a different build.

## 2026-12-01 — Initialize NUC-002 as a Colab-only descriptive study

- **Decision:** Extend the existing Qwen3-0.6B architecture inspection notebook into a reproducible staged study of the original checkpoint, pinned to `Qwen/Qwen3-0.6B` revision `c1899de289a04d12100db370d81485cdf75e47ca`. Keep checkpoint acquisition explicitly opt-in and confined to Google Colab. Do not train, fine-tune, prune, modify weights, or perform capability benchmarking in NUC-002.
- **Context:** The existing notebook retrieved configuration and repository metadata and contained initial optional weight shape/distribution inspection, but did not inventory/statistically analyze all tensors, compare lossless compression, analyze matrix structure, or package timestamped research outputs. The local laptop must not acquire PyTorch/TensorFlow/CUDA/large dependencies or the original checkpoint.
- **Evidence:** The pinned Hugging Face revision page was independently inspected on 2026-12-01 and displayed Apache-2.0 and the Safetensors checkpoint. The notebook independently asserts the published file size (1,503,300,328 bytes) and SHA-256 (`f47f71177f32bcd101b7573ec9171e6a57f4f4d31148d38e382306f42996874b`) against repository metadata at run time. NUC-001 is reported executed and committed as `67991a4`; its documented measurement gaps remain and its raw results are not modified here.
- **Interpretation constraint:** Weight statistics, entropy, storage compression, and low-rank reconstruction error cannot establish intelligence retention or safe parameter removal. Formal capability benchmarking is reserved for NUC-003. Storage compression alone does not establish lower inference memory or compute.
- **Status:** Experiment artifacts and notebook workflow initialized; no Colab checkpoint analysis or measured NUC-002 result is claimed by this decision.
- **Revisit when:** A Colab run archive with exact environment, artifact hash, settings, outputs, and limitations has been reviewed; use those findings to decide whether a separate compression hypothesis warrants controlled capability evaluation.

## 2026-12-01 — Preserve reviewed NUC-002 run and prepare NUC-003

- **Decision:** Preserve Colab run `20261201T120938Z` as immutable imported outputs after verifying all nine output file hashes declared in the archive provenance. Keep the executed notebook and its deterministic bounded sampler, but reset checkpoint acquisition to opt-in (`False`) for future runs. Keep the original result files unchanged; record the stale skipped-stage sentence in a separate review note.
- **Evidence:** The pinned original BF16 checkpoint size and SHA-256 recorded by Colab match published metadata. The 311-tensor inventory totals 751,632,384 serialized elements. Config-based embedding/head deduplication gives 596,049,920 parameters. The 7,168 difference from the earlier theoretical estimate is exactly 28 layers × 128-element Q norm + 128-element K norm vectors. Full embedding/head equality remains unverified despite matching recorded statistics and bounded-sample hashes.
- **Measured results:** 0 exact zeros, 0 nonfinite values, 3.2049% parameter-weighted absolute near-zero values at `|w| <= 0.001`, 10.5464 parameter-weighted BF16 bit-pattern entropy bits/scalar, and sample reductions of 20.2087% DEFLATE-6, 20.2015% GZIP-6, and 21.4251% Zstandard-3. All 933 sample reconstruction hash checks passed. Rank-64 randomized matrix reconstruction errors ranged from 90.5438% to 95.3127%.
- **Interpretation constraint:** No full-checkpoint compression, full tensor equality verification, inference, or capability/retention evaluation was performed. These results do not establish safe pruning or inference resource reductions.
- **Next:** Prepare NUC-003 as an original-precision BF16 capability baseline and freeze benchmark versions, licenses, prompts, scoring, runtime, and uncertainty protocol before execution. Keep four NUC-002 lossless research tasks proposed but unrun.
- **Revisit when:** NUC-003 has a frozen, reproducible protocol and NUC-002 follow-up tasks have explicit resource checks and round-trip acceptance evidence.
