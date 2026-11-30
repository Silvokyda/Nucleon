# Nucleon

**Intelligence at its core.**

Nucleon is a research and engineering project exploring how capable AI systems can run privately and entirely offline on consumer devices. The long-term work includes efficient models, compression methods, a native inference runtime, model packaging, developer SDKs, and an evaluation framework. This repository establishes the reproducible research foundation; it does not yet implement that ecosystem.

## Principles

- Production inference must work offline, without a required server, account, cloud fallback, or external inference API.
- Optimize for useful capability per unit of storage, RAM, computation, latency, and energy.
- Make experiments reproducible and distinguish measurements from targets and hypotheses.
- Respect model, dataset, and dependency licenses. Nucleon has no license assigned.

## Start here

- [Mission](docs/MISSION.md), [research charter](docs/RESEARCH_CHARTER.md), [roadmap](docs/ROADMAP.md)
- [Architecture](docs/ARCHITECTURE.md), [hardware](docs/HARDWARE.md)
- [Research library](docs/RESEARCH_LIBRARY.md), [benchmark protocol](docs/BENCHMARK_PROTOCOL.md), [decision log](docs/DECISION_LOG.md)
- [Experiment NUC-001](experiments/NUC-001/README.md)

## Current status

NUC-001 is a planned baseline, not a completed experiment. Its initial candidate is Qwen3-0.6B in GGUF Q4_K_M, run with a Windows CPU build of llama.cpp. No model or inference binary is bundled. See [the experiment configuration](experiments/NUC-001/config.json) and [environment check](scripts/check-environment.ps1).

## Initial workflow

1. Run `./scripts/check-environment.ps1` from PowerShell.
2. Review the free-space report before acquiring artifacts. No script downloads dependencies or models.
3. Place a verified GGUF model at `models/weights/qwen3-0.6b-q4_k_m.gguf` and Windows CPU `llama-cli.exe` / `llama-bench.exe` binaries under `runtime/bin/` (these are ignored by Git).
4. Run `./scripts/run-inference.ps1` and `./scripts/run-benchmark.ps1`.
5. Record provenance and measurements in `experiments/NUC-001/results/` using the documented protocol.

Confirm the model repository, immutable revision, license, artifact checksum, and the chosen llama.cpp release before the experiment. Initial values are candidates, not verified artifact metadata.

## Repository map

`docs/` contains project and research protocols; `research/` holds exploratory work; `experiments/` records controlled trials; `benchmarks/` documents evaluation; `models/` and `datasets/` track artifact provenance without storing large files; `runtime/`, `scripts/`, `tools/`, and `apps/` reserve focused areas for future engineering.

## License

No license is assigned to this repository. Do not infer permission to reuse or redistribute its contents. Third-party artifacts retain their own terms.
