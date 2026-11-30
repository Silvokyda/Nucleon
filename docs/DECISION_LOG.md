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
