# NUC-001 — Cross-Device Offline Inference Baseline

**Status:** Pinned artifacts acquired and checksums verified. The self-contained runner is prepared and passed its online preflight; actual inference and performance measurements await manual offline execution.

## Research question

Can a quantized open-weight language model execute entirely offline on ordinary consumer hardware with acceptable memory consumption and inference performance?

## Candidate setup

See `config.json` and `artifact-manifest.json`. Hugging Face metadata pins the model file repository/revision, declared license, exact size, and published SHA-256. The local model is 484,220,000 bytes and its SHA-256 matches the published value. The llama.cpp b12774 Windows x64 CPU prerelease archive and its published SHA-256 are also verified; extracted `runtime/bin/` files total 53,841,408 bytes. No automatic download is provided.

The initial quantized model is a runtime baseline only. Evaluate an original-precision version in a subsequent controlled comparison before making capability-retention claims.

## Targets (not results)

- Model storage below 500 MB.
- Peak process memory below 2 GB.
- Laptop generation speed at least 15 tokens/second.
- Mobile generation speed at least 5 tokens/second.
- Zero network dependency, no server, and no cloud fallback.

## Run prerequisites

1. The 10 GB C: free-space gate was satisfied before the approved downloads and remains satisfied (21.4 GB observed after acquisition).
2. Use the pinned b12774 Windows x64 CPU prerelease archive and verify its SHA-256.
3. Verify the model metadata in `artifact-manifest.json`, then locally verify the downloaded file checksum.
4. The pinned b12774 Windows x64 CPU binaries are acquired under ignored `runtime/bin/`; their release metadata, checksums, and inspected help are recorded in `artifact-manifest.json` and `results/`.
5. Before the verification and performance runs, manually disconnect all network access; the assistant will not disable networking. Then run the scripts using `--offline` and the documented protocol.
6. The self-contained runner creates a run-specific `results.json`, `summary.md`, and raw output/diagnostic files. Keep those files together; do not treat smoke responses as scored capability results.

## Self-contained offline runner

From the repository root, run the following command after manually disconnecting Wi-Fi, Ethernet, VPN, tethering, and other network access:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\run-nuc001-offline.ps1
```

The runner reuses the local verified model/runtime, `config.json`, and all six prompts in `smoke-prompts.json`. It asks for the exact confirmation `DISCONNECTED`, runs the smoke prompts at the configured 4-thread setting, then runs llama-bench with 1, 2, 4, and 8 threads and three repetitions per configuration, plus three repeated llama-cli profiles per configuration for loading, diagnostic timing, and memory sampling. It writes raw stdout and stderr separately, `results.json`, and `summary.md` into a timestamped directory under `experiments/NUC-001/results/`.

The runner records adapter and active default-route snapshots before and after execution. Those observations do not prove whether a network request was attempted; no packet capture, firewall enforcement, or request tracing is included. Exact time to first token is unavailable; first stdout byte is retained only as a proxy. Missing runtime timing fields remain null. Energy and thermal measurements are unavailable. Smoke prompts are functionality checks, not an intelligence score, and no original-precision capability baseline exists.

An online, inference-free preflight can be run with `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\run-nuc001-offline.ps1 -PreflightOnly`.

## Result format

Copy `results/result-template.json` to a run-specific JSON file, fill measured values only, and retain `null` where unavailable. Keep raw CLI output beside it. Measure prompt processing, generation, time to first token, model loading, peak process RAM, storage, context, energy/thermal observations, and the offline verification method.
