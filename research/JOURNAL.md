# Research journal

## 2026-12-01 — NUC-002 Qwen3-0.6B anatomy run reviewed

**Evidence class: measured findings** from Colab run `20261201T120938Z`, pinned to `Qwen/Qwen3-0.6B` revision `c1899de289a04d12100db370d81485cdf75e47ca`. The 1,503,300,328-byte BF16 Safetensors checkpoint hash matched the published SHA-256. The downloaded results archive was 209,849 bytes; all 9 hashes declared by its provenance manifest were verified before import. Details and files: [NUC-002 run summary](../experiments/NUC-002/summary.md), [imported outputs](../experiments/NUC-002/results/run-20261201T120938Z/).

**Measured:** 311 stored BF16 tensors and 751,632,384 serialized elements; config-based deduplicated count 596,049,920. The 7,168 difference from the earlier theoretical count is exactly the 28 layers of Q/K norm vectors (128 values each). The two vocabulary matrices have identical recorded statistics and bounded-sample hashes, but full-tensor equality is unverified. Full scan found zero exact zeros and zero nonfinite values; parameter-weighted absolute near-zero rate was 3.2049%. Parameter-weighted per-tensor BF16 bit-pattern entropy was 10.5464 bits/scalar.

**Measured:** sample byte reductions were 20.2087% for DEFLATE-6, 20.2015% for GZIP-6, and 21.4251% for Zstandard-3. All 933 sample round-trip hashes matched. Six matrices were analyzed using randomized range finder/projected SVD; rank-64 relative Frobenius errors ranged from 90.54% to 95.31%.

**Limitations:** no full-checkpoint compression, full tensor equality comparison, inference, or formal capability benchmark was performed. No intelligence-retention or safe-pruning conclusion follows. The archive's `results.json` contains a stale skipped-stage note; raw output was preserved and the defect is described in the run review notes.

**Next:** run NUC-003 only after its evaluation protocol, dataset versions/licenses, prompts, scoring rules, and runtime conditions are frozen. NUC-002 follow-ups are planned in `experiments/NUC-002/follow-up-plan.md`; none has been executed.
