# NUC-002 — Model Anatomy and Weight Analysis

**Status:** first Colab run completed and archived; no capability benchmark was performed.

## Research question

What architectural, numerical, statistical, information-theoretic, and matrix-structure properties are observable in the original Qwen3-0.6B checkpoint, and which might motivate later, separately evaluated compression hypotheses?

## Scope and integrity

The experiment inspects the pinned original `Qwen/Qwen3-0.6B` checkpoint at revision `c1899de289a04d12100db370d81485cdf75e47ca`. It does not train, fine-tune, prune, modify weights, or perform capability benchmarking. Weight statistics, entropy, compression ratios, and matrix reconstruction errors do not establish intelligence retention or safe removability of parameters. Formal capability evaluation is NUC-003.

Use Google Colab for all checkpoint work. Metadata/configuration retrieval is small and does not fetch weights. The 1,503,300,328-byte checkpoint download is explicitly opt-in in the notebook (`DOWNLOAD_ORIGINAL_WEIGHTS = False` by default), limited to Colab, size-checked, and SHA-256-checked. Never download it to the Windows laptop. Review the pinned repository license and third-party terms before reuse.

## Reproducibility

The notebook pins the model ID, revision, file name, published size and checksum, analysis seed, thresholds, sample bounds, compression levels, and randomized matrix sketch settings. Each Colab run records UTC time, Python/platform/runtime and dependency versions, actual checkpoint size/hash when acquired, exact output hashes, and skipped/unavailable measurements. Sampling is deterministic under the recorded seed. Run outputs are isolated under a UTC timestamped directory. The synchronized notebook preserves the successful executed run outputs and deterministic bounded sampler; its source checkpoint flag is reset to opt-in for future runs.

Do not fill in template values with estimates. Mark measurements skipped if the checkpoint was not acquired. Preserve each run archive and its provenance together. Historical cell outputs may reflect the completed run's `True` acquisition flag while the source default remains `False`; the notebook introduction identifies that distinction.

## Run

1. Open `research/notebooks/qwen3_0_6b_architecture_inspection.ipynb` in Google Colab and select a runtime with enough free storage (at least the published checkpoint size plus 1 GB headroom; additional space is needed if enabling full-file compression).
2. Run the metadata/configuration cells with `DOWNLOAD_ORIGINAL_WEIGHTS = False` to verify pinned metadata and inspect the theoretical architecture.
3. To perform Stages B–F, explicitly set `INSTALL_MISSING_ANALYSIS_PACKAGES = True` only if Safetensors or Zstandard is missing, run that cell, set `DOWNLOAD_ORIGINAL_WEIGHTS = True`, then rerun from the setup cell through the end. The notebook uses the Colab-provided PyTorch and does not install it. Check the printed free-space gate before acquisition.
4. Full-checkpoint compression is separately opt-in with `RUN_FULL_CHECKPOINT_COMPRESSION = True`; it streams the file and checks scratch-space headroom. Sample compression is the default.
5. The final cell creates and downloads a ZIP with research outputs/configuration/provenance only. It excludes the checkpoint and temporary compression files. Download the archive from Colab before the ephemeral runtime is closed.

## Completed run

The first run is [run-20261201T120938Z](results/run-20261201T120938Z/summary.md). Its ZIP was imported from `NUC-002-20261201T120938Z-research-outputs (3).zip`; all nine hashes declared in `provenance.json` were verified before extraction. `import-manifest.json` records the archive SHA-256. `review-notes.md` records reconciliations and limitations without altering the hash-verified Colab outputs. See [summary.md](summary.md) for reviewed findings.

## Outputs

Each run attempts to produce `architecture.json`, `tensor_inventory.csv`, `weight_statistics.csv`, `compression_results.csv`, `matrix_analysis.csv`, `results.json`, `summary.md`, `provenance.json`, and plots. When checkpoint acquisition is skipped, tensor-analysis outputs are explicitly absent/skipped rather than fabricated. The ZIP is named `NUC-002-<run-id>-research-outputs.zip`.

## Known limitations

- Colab runtime and hardware vary; timings are descriptive and environment-specific.
- Percentiles/outlier values and spectral analysis are sampled/approximate as stated in output metadata. Exact full SVD is not attempted.
- Peak memory is not instrumented by default. Full compression can require substantial time and scratch storage.
- The 7,168-element theoretical-count difference is explained by inventory entries for Q/K normalization weights: 28 layers × (128 + 128) elements. This is a tensor-shape reconciliation, not an unexplained file-size attribution.
- The checkpoint is 35,560 bytes larger than the total tensor payload; the run did not inspect Safetensors header/padding details to attribute that difference.
- No capability, downstream quality, inference memory, latency, or energy conclusion follows from these measurements.

## Follow-up

See [follow-up-plan.md](follow-up-plan.md) for proposed, not-yet-run work on full embedding/head equality, full-checkpoint lossless compression, BF16 byte-plane entropy coding, and the existing NUC-001 GGUF artifact. No follow-up compression experiment has been run.
