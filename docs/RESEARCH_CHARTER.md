# Research charter

## Research objective

Study the capability, resource cost, and engineering requirements of useful AI systems that can run locally without network access. Seek gains through measurement and defensible experiments, not branding or model-size claims.

## Non-negotiable system properties

- Inference works with networking disabled and without any remote service.
- No required account, authentication, server, API key, or cloud fallback.
- Privacy by design: prompts and local artifacts remain on the user's device unless the user explicitly exports them.
- Target consumer hardware; measure storage, peak RAM, compute, latency, and energy where practical.
- Keep experiments reproducible and dependencies minimal.
- Use models and datasets whose terms permit the intended research and distribution.

Cloud compute can support research, training, evaluation, and compression. It cannot be a production inference dependency.

## Evidence discipline

Use explicit labels:

- **Established finding:** supported by cited prior work or repeatedly verified engineering behavior.
- **Hypothesis:** a question or proposed explanation that needs an experiment.
- **Target:** a desired threshold not yet achieved or measured.
- **Measured result:** a value observed with recorded artifact, runtime, configuration, device, and method.

Do not promote a target to a result or present a benchmark score as proof of general intelligence. Report uncertainty, scope, and limitations. Preserve negative and inconclusive results.

## Compression and evaluation

Compare compressed models to an original-precision reference under identical evaluation conditions. Separate training, calibration, and evaluation data. Measure absolute scores, relative retention, and statistical uncertainty. A score ratio is meaningful only alongside task coverage and measurement details.

## Hardware-first scope

The initial reference is the Windows research laptop and OPPO A77s described in [HARDWARE.md](HARDWARE.md). CPU inference is the starting point. GPU or accelerator paths require demonstrated support and separate measurements.

## Research conduct

Record provenance, artifact hashes, commands, versions, and deviations. Avoid unnecessary dependency installation and large downloads. Do not add a repository license without owner approval; preserve third-party licenses.
