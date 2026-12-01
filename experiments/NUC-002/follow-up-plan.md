# NUC-002 follow-up research tasks

**Status:** proposed; not started. No additional large experiment is authorized or performed by this plan.

The source artifact remains the pinned Qwen/Qwen3-0.6B BF16 Safetensors revision recorded in `config.json`. Any checkpoint-based follow-up must run in Colab, keep download opt-in, use free-space/time gates, preserve source files, and verify exact reconstruction. Compression success is a storage result only; it is not evidence of lower inference memory/compute or retained capability.

## FU-1 — Verify embedding/output-head full-tensor equality

- Compare `model.embed_tokens.weight` with `lm_head.weight` across every BF16 element. First confirm shapes, dtype, element ordering, and raw bytes; report both byte-identical and numerical equality results.
- Use sequential bounded reads or memory-mapped slices. Do not copy the full tensors to simultaneous resident buffers.
- Record compared element/byte counts, chunk size, method, runtime, SHA-256 of each complete tensor stream, equality outcome, and any mismatching offsets/counts.
- Acceptance: exact stream hashes and element comparison complete for both full tensors, or an explicit failure/partial status with the first mismatch evidence. Until then, retain config-based deduplication as an assumption.

## FU-2 — Full-checkpoint lossless compression

- Compare DEFLATE-6, GZIP-6, and Zstandard-3 on the exact pinned checkpoint bytes. Keep codecs and levels fixed to the sampled run for direct method continuity.
- Before starting, record free disk, available RAM, expected source and worst-case temporary output sizes, and runtime budget. Run one codec at a time; stream bounded chunks and keep temporary outputs outside the results archive.
- Decompress each result and verify exact byte count and SHA-256 equality to the original. Record original/compressed bytes, ratio, encode/decode duration, available peak-memory measure, and hardware/runtime.
- Acceptance: checksummed exact reconstruction for every completed codec. If resource gates fail, record a skipped result; do not infer a full-checkpoint ratio from sample ratios.

## FU-3 — BF16 byte-plane entropy coding

- Prototype a reversible transform that separates each BF16 word into documented high/low byte planes while preserving byte order, then compress each plane with a documented lossless codec. Include framing, lengths, checksums, and any per-plane metadata in final size.
- Begin with bounded samples; gate any full-checkpoint pass on FU-2 resource checks. Measure transform/encode/decode duration and peak memory where available.
- Verify bit-exact reconstruction before reporting compression. Compare against ordinary compression of the same bytes at matched codec settings.
- Acceptance: a reproducible encoder/decoder specification and exact reconstructed SHA-256; no claim that entropy estimates guarantee compression gains.

## FU-4 — Lossless compression of the existing NUC-001 GGUF artifact

- Artifact identity from `experiments/NUC-001/artifact-manifest.json`: `QuantFactory/Qwen3-0.6B-GGUF`, revision `898fbebea59d00726d5c94f820cca987ebe29c42`, `Qwen3-0.6B.Q4_K_M.gguf`, 484,220,000 bytes, SHA-256 `7af3fdf842f87b24672f8a7f1dd50404043f0bfb71093ff91c31d2b49df4631d`.
- Before any run, confirm the local ignored artifact exists and recompute size/hash. Do not print or commit model bytes. Preserve the GGUF unchanged and write compressed outputs to temporary ignored storage.
- Use the same codec/level matrix and exact round-trip checks as FU-2. Record artifact provenance, size, timings, disk and memory gate, and reconstructed SHA-256.
- Acceptance: every completed codec reconstructs the exact original GGUF. Results describe storage compression only; they say nothing about quality or inference-time RAM/compute.

## Sequencing and reporting

FU-1 is small enough to run first in Colab. FU-2/FU-3 require explicit resource gates and remain unrun. FU-4 uses the already acquired NUC-001 file only after independent local hash verification. Keep every result in a new timestamped run directory; never rewrite NUC-001 raw results or this imported NUC-002 run. Any capability-affecting/compressed-model comparison belongs after the NUC-003 original-precision baseline and must use its frozen evaluation conditions.
