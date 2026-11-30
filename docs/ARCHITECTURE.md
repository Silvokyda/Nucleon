# Initial architecture

## Current boundary

The repository is a research workspace. Its first executable path is a local command-line model and runtime invoked by PowerShell scripts. Model weights and downloaded binaries live in ignored local directories. Experiment configuration and results provenance remain versionable.

```text
PowerShell experiment scripts
        │ local process invocation
        ▼
llama.cpp CPU command-line tools ─── GGUF model file
        │
        └── recorded stdout / metrics / configuration
```

No network service, backend API, remote inference, account, or cloud fallback belongs on this inference path.

## Initial choices

- **Model family:** Qwen3-0.6B as a starting candidate, subject to exact artifact and license verification.
- **Artifact:** GGUF Q4_K_M as the initial quantized baseline candidate. Approximate size near 484 MB is a planning estimate, not a verified artifact measurement.
- **Engine:** llama.cpp precompiled Windows CPU binaries to avoid a source build on the current laptop.
- **Initial settings:** context 2048 tokens and 4 CPU threads, configurable at invocation.

These decisions are provisional and recorded in `DECISION_LOG.md`. A quantized baseline alone cannot establish intelligence retention; evaluate an original-precision artifact subsequently.

## Repository responsibilities

- `docs/`: mission, constraints, scientific protocol, architecture decisions.
- `research/`: exploratory notes, notebooks, and method investigations.
- `experiments/`: immutable-enough configurations, notes, and attributable results.
- `models/`, `datasets/`: manifests and license/provenance records, not large artifacts.
- `benchmarks/`: evaluation definitions and reporting conventions.
- `runtime/`: downloaded local runtime binaries and future runtime research.
- `scripts/`: small reproducible orchestration and diagnostics.
- `apps/`: future device-facing prototypes, not initialized yet.

## Future evolution criteria

Do not prematurely define an SDK or package format. First establish inference, evaluation, mobile feasibility, and concrete integration requirements. Any future native boundary should have no network requirement and should make resource use observable.
