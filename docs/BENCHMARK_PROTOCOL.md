# Benchmark protocol

## Goals

Report both capability and resource use under controlled, reproducible conditions. No single benchmark demonstrates universal intelligence or full equivalence between models.

## Capability dimensions

- General knowledge
- Mathematical reasoning
- Logical reasoning
- Coding
- Instruction following
- Language comprehension
- Generalization
- Truthfulness
- Multilingual capabilities
- Context retention

Potential benchmark sets include MMLU, MMLU-Pro, GSM8K, HumanEval, MBPP, ARC, HellaSwag, IFEval, and TruthfulQA. Select versions, subsets, prompts, licenses, and scoring rules explicitly before use. Confirm that the evaluation harness and data fit the offline/privacy and storage constraints.

## Controlled comparisons

Compare original-precision and compressed variants using the same model lineage where possible, evaluation data and split, prompt template, tokenizer, decoding settings, context limit, stopping rules, runtime, device, and scoring implementation. Keep training, calibration, and evaluation examples separate. Record any mismatch as a limitation.

Measure absolute scores, paired differences where available, relative capability retention, and statistical uncertainty (for example bootstrap confidence intervals where suitable). Report task-level results; aggregate scores must not conceal regressions.

Capability retention formula:

```text
R = compressed_score / original_score × 100
```

Storage reduction formula:

```text
Reduction = (1 - compressed_size / original_size) × 100
```

The ratios depend on compatible metrics and artifact boundaries. State units and whether sizes include tokenizer/configuration files. Retention does not prove universal intelligence equivalence.

## Performance and resource measurements

Record model loading time; prompt processing speed; generation speed; time to first token; peak process RAM; model and package storage; context; CPU thread count; backend; energy when measurable; and thermal throttling when measurable. Distinguish cold and warm runs. Note OS, power mode, device temperature, background load, and measurement tooling.

For NUC-001 initial targets are model file <500 MB, peak process memory <2 GB, laptop generation >=15 tokens/s, mobile generation >=5 tokens/s, and no network dependency. These are targets, not results.

## Network isolation evidence

Record a concrete method such as OS firewall denial of outbound access for the inference process plus network-interface capture or equivalent observation during the run. Explain what was monitored and duration. A lack of observed traffic in a normal connected run alone is weaker evidence than enforced isolation.

## Provenance and result record

For every run, record artifact repository and immutable revision, file name and SHA-256, license, quantization, runtime release/build identifier, binary provenance, hardware, OS, exact command, config, prompt/data source and revision, timestamp, output, all requested metrics, deviations, and offline verification method. Preserve raw output and machine-readable summaries. Do not fill missing values with estimates.

See `experiments/NUC-001/README.md` for the initial result schema and configuration.
