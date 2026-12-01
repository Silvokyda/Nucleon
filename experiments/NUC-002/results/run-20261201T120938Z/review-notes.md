# Repository review notes for run 20261201T120938Z

These notes supplement, and do not alter, the Colab-exported raw files. The archive's `results.json`, `provenance.json`, CSVs, plots, and config files are preserved as imported.

## Import and provenance check

- Downloaded archive: `NUC-002-20261201T120938Z-research-outputs (3).zip`.
- Archive size: 209,849 bytes.
- Archive SHA-256: `c104f9fce3176ae5a37a48d645cde07463af87730d71b10f02c181074857a77e`.
- All 9 output files listed by `provenance.json` were checked for both declared size and SHA-256 before extraction.
- The recorded checkpoint SHA-256 and exact size match the pinned published metadata. The archive contains no checkpoint.
- The downloaded executed notebook was synchronized separately to `research/notebooks/qwen3_0_6b_architecture_inspection.ipynb`; its deterministic bounded sampler is retained. The source acquisition flag is set to `False` for future runs. Historical outputs remain from the completed run when it was `True`.

## Reconciliation

The original theoretical unique-parameter formula yielded 596,042,752. The inventory-based count after config-declared embedding/head deduplication is 596,049,920, a 7,168-element difference. The inventory contains 56 `q_norm.weight` and `k_norm.weight` vectors with shape `[128]`; 56 × 128 = 7,168, equal to 28 layers × (128 + 128). These Q/K normalization weights were absent from the earlier theoretical formula. This explains the parameter-count difference; it does not explain the separate 35,560-byte checkpoint-versus-tensor-payload difference.

`model.embed_tokens.weight` and `lm_head.weight` have the same shape and dtype and identical recorded statistics. Their bounded compression samples also have identical input hashes and matching reconstructed sample hashes. Full-tensor equality was not tested. Therefore 596,049,920 is explicitly a **config-based deduplicated** count, not a byte-verified unique-value count.

## Reviewed CSV calculations

- Tensor inventory: 311/311 BF16 tensors; 751,632,384 serialized elements.
- Exact full-scan totals: 0 zeros, 0 nonfinite values.
- Near-zero rate: weighted using each tensor's exact scan percentage and parameter count; `|w| <= 0.001`, 3.2048769%.
- Bit-pattern entropy: parameter-weighted average of the per-tensor exact BF16 bit-pattern histogram entropies, 10.5463812 bits/scalar.
- Compression CSV: 933 rows, 311 per codec, 52,035,584 sampled input bytes per codec; all 933 `reconstruction_sha256_equal` checks are true.
  - DEFLATE-6: 41,519,866 compressed bytes; 20.2087% sample reduction.
  - GZIP-6: 41,523,598 compressed bytes; 20.2015% sample reduction.
  - Zstandard-3: 40,886,924 compressed bytes; 21.4251% sample reduction.
- Matrix CSV: rank-64 errors across six analyzed matrices range from 90.5438% to 95.3127%; method is randomized range finder plus projected SVD, not exact full SVD.

## Archive reporting defect

The raw `results.json` contains a `measurement_gaps` entry saying no measurements are populated for stages skipped when `DOWNLOAD_ORIGINAL_WEIGHTS=False`. This statement is stale for this run: provenance says checkpoint acquisition succeeded, and the archive contains populated tensor, weight-statistics, compression, and matrix-analysis files. Preserve the raw JSON and interpret that one entry as a reporting defect; the run is not otherwise marked skipped.

## Limitations

- Percentiles and outlier summaries are based on deterministic samples capped at 200,000 values per tensor; extrema, moments, zero/nonfinite counts, and threshold counts scan tensor values sequentially.
- Compression tests only contiguous bounded tensor samples (up to 256 KiB per tensor); no full-checkpoint compression result exists. Timings are Colab-specific, and peak memory is unavailable.
- Matrix analysis used sketch rank up to 96 and omitted exact full SVD. Theoretical factor-count reductions and reconstruction errors do not establish capability retention or practical speed/storage wins.
- The checkpoint file is 35,560 bytes larger than tensor numerical payload totals; the archive does not inspect enough format details to attribute the difference.
- No inference, capability benchmark, training, fine-tuning, pruning, or weight modification was performed.
