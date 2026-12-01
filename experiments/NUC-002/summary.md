# NUC-002 — Reviewed run summary

## Status

**Measured, archived, and provenance-reviewed.** This is a descriptive model-anatomy study. It did not run inference or formal capability tests and did not measure intelligence retention.

## Provenance

- Model: `Qwen/Qwen3-0.6B`, pinned revision `c1899de289a04d12100db370d81485cdf75e47ca`.
- Checkpoint: `model.safetensors`, 1,503,300,328 bytes, SHA-256 `f47f71177f32bcd101b7573ec9171e6a57f4f4d31148d38e382306f42996874b`.
- Run: `20261201T120938Z`, Google Colab T4; Python 3.13.16, NumPy 2.4.6, pandas 2.2.3, matplotlib 3.10.0, PyTorch 2.14.1+cu130, Safetensors 0.8.0, Zstandard 0.25.0; seed 20261201.
- Archive import: 9 output hashes declared in `provenance.json` verified; the pinned checkpoint hash and size recorded by the run match the published values. `results/run-20261201T120938Z/import-manifest.json` records the downloaded archive SHA-256.

## Reviewed measured findings

- Architecture metadata: 28 Transformer layers, hidden size 1,024, intermediate size 3,072, 16 query heads, 8 key/value heads, head dimension 128, vocabulary size 151,936, tied embeddings declared by config, BF16, and SiLU.
- Tensor inventory: 311 tensors; all stored tensors are BF16; 751,632,384 serialized elements. Config-based deduplication of one embedding/output-head copy gives 596,049,920 parameters. Full-tensor equality of those two matrices remains unverified.
- Theoretical count: 596,042,752. The 7,168-element difference is accounted for by the 56 inventoried Q/K norm vectors: 28 layers × (128 Q-norm + 128 K-norm elements). This term was absent from the theoretical formula.
- The two embedding/output-head tensors have identical recorded statistics and identical hashes for their bounded compression samples. This is not a full-tensor equality check.
- Exact full-scan counts: 0 exact-zero weights and 0 nonfinite weights. Parameter-weighted absolute near-zero rate at `|w| <= 0.001`: 3.2049%.
- Parameter-weighted per-tensor BF16 bit-pattern entropy: 10.5464 bits per scalar. This measures empirical encoding patterns, not semantic or task information.
- Bounded sample compression, using up to 256 KiB from each tensor: DEFLATE level 6 reduced aggregate sampled bytes by 20.2087%; GZIP level 6 by 20.2015%; Zstandard level 3 by 21.4251%. All 933 sample reconstruction SHA-256 checks passed. Full-checkpoint compression was not run.
- Randomized range finder plus projected SVD analyzed six matrices from layers 0, 14, and 27, at reconstruction ranks 8, 16, 32, and 64 (24 rows). Rank-64 relative Frobenius errors ranged from 90.5438% to 95.3127%. No full SVD or weight replacement was performed.

## Interpretation limits

Percentiles/outlier summaries use deterministic samples capped at 200,000 values per tensor; spectral values are randomized approximations with sketch rank at most 96. Compression used contiguous bounded samples, so its ratios do not estimate whole-checkpoint ratios. Peak memory was not instrumented. The 35,560-byte gap between checkpoint size and tensor payload was observed but not attributed. None of these measurements establishes safe pruning, capability retention, lower inference memory, or lower inference computation.

See the hash-preserved outputs in [`results/run-20261201T120938Z/`](results/run-20261201T120938Z/) and its [`review-notes.md`](results/run-20261201T120938Z/review-notes.md).
