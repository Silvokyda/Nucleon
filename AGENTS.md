# Engineering and research instructions

These instructions apply to all coding and research agents working in this repository.

## Mission constraints

- Production inference must be fully offline. Do not add a mandatory backend, authentication, external inference API, or cloud fallback.
- Prefer consumer hardware and low storage, RAM, compute, latency, and energy costs. The initial reference laptop and phone are documented in `docs/HARDWARE.md`.
- Do not add dependencies or abstraction layers without a demonstrated need. Do not introduce cloud-serving assumptions into the runtime.
- Do not add an open-source license to Nucleon without owner approval. Preserve third-party license obligations.

## Scientific integrity

- Label statements as established findings, hypotheses, targets, or measured results where ambiguity is possible.
- Never invent model metadata, citations, benchmark outcomes, device measurements, or completed experiment claims.
- Record exact artifact identifiers/revisions, hashes, tool versions, commands/configuration, hardware, and evaluation conditions.
- Compare original and compressed variants on the same datasets, prompts, decoding settings, and hardware. Keep training, calibration, and evaluation data separate.
- Report uncertainty and limitations. Benchmark retention is not proof of universal intelligence equivalence.
- Prefer primary papers, project documentation, and reproducible evidence. Update `docs/DECISION_LOG.md` for durable architecture choices.

## Implementation

- Keep scripts repository-relative, explicit, and safe to run. Never silently download dependencies, models, or datasets.
- Check disk space and report expected artifact sizes before any large download. Do not perform destructive cleanup.
- Keep model weights, downloaded runtime binaries, datasets, caches, secrets, and generated build outputs out of Git. Track manifests, experiment configs, and useful results.
- Validate configuration formats and PowerShell syntax for changes to those files. Do not claim a script or experiment ran unless it did.
- Do not initialize apps, install ML frameworks, add CUDA/Docker, or build speculative SDKs/runtime layers without a scoped request.
- Avoid user-specific absolute paths in project files.

## Workflow

- Inspect repository state before editing; preserve existing remotes and user changes.
- Do not push, publish, or assign a repository license without explicit authorization.
- Report what changed, what was checked, and any remaining manual steps.
