# NUC-001 offline run summary

- Run ID: 20261201-105507-617
- Status: preflight_only_inference_not_run
- Model SHA-256 verified at run start: True
- llama.cpp: b12774 (171527522610996f5f0acf12334e185156ca8f44); CPU, zero GPU layers
- Manual offline confirmation recorded: False
- Adapter/route snapshots are observations only and do not prove no network requests were attempted.
- Exact time to first token: unavailable; first stdout byte is recorded only as a proxy.
- Energy and thermal measurements: unavailable.
- This smoke run is not a statistically meaningful intelligence evaluation. Original-precision capability baseline is not established.

## Smoke prompts


## Thread benchmarks

| Threads | Prompt processing (tokens/s) | Generation (tokens/s) | CLI load time median (ms) | First stdout byte proxy median (ms) | Peak CLI working set max (bytes) |
|---:|---:|---:|---:|---:|---:|

Rates come from llama-bench JSON where parseable; per-run raw JSON and CLI logs are retained beside this report. Loading and memory are measured by separate repeated llama-cli profile runs. First stdout byte is not exact TTFT. Missing values remain null in results.json.

