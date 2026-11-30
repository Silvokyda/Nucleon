# NUC-001 — Cross-Device Offline Inference Baseline

**Status:** Awaiting artifact download approval. No inference run has been performed.

## Research question

Can a quantized open-weight language model execute entirely offline on ordinary consumer hardware with acceptable memory consumption and inference performance?

## Candidate setup

See `config.json` and `artifact-manifest.json`. Hugging Face metadata now pins the model file repository/revision, declared license, exact size, and published SHA-256; the artifact is not downloaded, so its local hash remains unverified. The selected runtime is llama.cpp b12774 Windows x64 CPU, a prerelease explicitly approved for this experiment. Its source URL, archive size, published SHA-256, architecture, and prerelease status are in the manifest. No automatic download is provided.

The initial quantized model is a runtime baseline only. Evaluate an original-precision version in a subsequent controlled comparison before making capability-retention claims.

## Targets (not results)

- Model storage below 500 MB.
- Peak process memory below 2 GB.
- Laptop generation speed at least 15 tokens/second.
- Mobile generation speed at least 5 tokens/second.
- Zero network dependency, no server, and no cloud fallback.

## Run prerequisites

1. Ensure C: has at least 10 GB free and obtain separate explicit approval before any artifact download.
2. Use the pinned b12774 Windows x64 CPU prerelease archive and verify its SHA-256.
3. Verify the model metadata in `artifact-manifest.json`, then locally verify the downloaded file checksum.
4. Obtain compatible precompiled Windows CPU `llama-cli.exe` and `llama-bench.exe`; inspect their release and help output. Place them under ignored `runtime/bin/`.
5. Run the scripts with networking explicitly denied/monitored according to `docs/BENCHMARK_PROTOCOL.md`.
6. Record outputs and complete `results/result-template.json` for each run. Use separate run IDs and retain raw output.

## Result format

Copy `results/result-template.json` to a run-specific JSON file, fill measured values only, and retain `null` where unavailable. Keep raw CLI output beside it. Measure prompt processing, generation, time to first token, model loading, peak process RAM, storage, context, energy/thermal observations, and the offline verification method.
