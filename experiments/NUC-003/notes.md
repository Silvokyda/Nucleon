# NUC-003 preparation notes

## Status

Prepared on 2026-12-01, not run. No checkpoint or dataset download occurred during preparation.

## Provenance target

The original BF16 source is `Qwen/Qwen3-0.6B`, revision `c1899de289a04d12100db370d81485cdf75e47ca`, `model.safetensors`, 1,503,300,328 bytes, SHA-256 `f47f71177f32bcd101b7573ec9171e6a57f4f4d31148d38e382306f42996874b`. NUC-002 verified this checkpoint hash in its Colab run; NUC-003 must independently verify it at its own acquisition.

## Pre-run decisions still required

1. Select the benchmark tasks/subsets and establish their immutable dataset versions, licenses, permitted use, splits, and example selection.
2. Freeze prompt templates, Qwen3 reasoning mode, tokenizer revision, decoding and stopping settings, context length, scoring code, and error handling per task.
3. Freeze hardware/runtime and evaluation harness; ensure later compressed comparisons can reproduce those conditions.
4. Choose sample sizes and uncertainty calculations before seeing model scores.
5. Estimate Colab storage/RAM/time requirements and keep checkpoint/dataset acquisition explicit and opt-in.

See `README.md`, `config.json`, and `results/result-template.json`. Until those choices are frozen, this experiment is prepared but not execution-ready.
