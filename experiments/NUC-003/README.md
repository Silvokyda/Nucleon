# NUC-003 — Original-Precision Capability Baseline

**Status:** prepared, not executed. No evaluation data or original checkpoint has been downloaded for NUC-003.

## Objective

Establish a reproducible capability reference for the original, unmodified Qwen3-0.6B BF16 model before evaluating any compressed variant. This is a task-level baseline, not a claim of universal intelligence.

## Pinned model

- Repository: `Qwen/Qwen3-0.6B`
- Revision: `c1899de289a04d12100db370d81485cdf75e47ca`
- File: `model.safetensors`
- Published size: 1,503,300,328 bytes
- Published SHA-256: `f47f71177f32bcd101b7573ec9171e6a57f4f4d31148d38e382306f42996874b`
- Format/precision: original BF16; no quantization or weight modification.

## Execution constraints

Checkpoint and evaluation workloads are Colab-only unless a later, separately approved protocol establishes another controlled environment. Acquisition stays opt-in. This prepared task has not installed dependencies, fetched datasets, downloaded weights, loaded the model, or run evaluation.

Before execution, freeze the selected benchmark(s), exact dataset/revision/splits, license and allowed use, prompt/template, tokenizer, scoring implementation, decoding/stopping/context settings, runtime version, hardware, sample size, uncertainty method, and data/caching plan. Use the existing [benchmark protocol](../../docs/BENCHMARK_PROTOCOL.md). Candidate task families listed there are options only, not selected datasets.

For later compressed-model comparisons, use the same examples, prompts, tokenizer, decoding settings, scoring code, runtime/device where possible, and report paired task-level changes with uncertainty. Keep any calibration data separate from evaluation data. Do not use NUC-002 statistics as capability evidence.

## Outputs

The planned output schema is `results/result-template.json`. A run must preserve exact provenance, environment, protocol, raw model responses or sufficient auditable records, task scores, skipped items, and limitations in a new timestamped results directory. Missing measurements remain null; this preparation document is not a result.

## Execution gate

NUC-003 remains unexecuted until the evaluation protocol is frozen and artifact/dataset licensing and resource requirements are reviewed. No formal benchmark has been run by preparing these files.
