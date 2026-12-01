# NUC-002 run summary

- Run: `20261201T120938Z`
- Status: `measured`
- Model: `Qwen/Qwen3-0.6B` revision `c1899de289a04d12100db370d81485cdf75e47ca`
- Checkpoint acquired in Colab: `True`
- This is descriptive model anatomy and weight analysis; no capability benchmark or retention claim was performed.

## Findings

- Published architecture metadata and theoretical count are in `architecture.json`.
- Tensor, weight, compression, and matrix measurements are present only when checkpoint acquisition and analysis completed.
- Full checkpoint size includes non-tensor serialization overhead; inspect recorded tensor dtype/byte totals before attributing any discrepancy.

## Limitations

- No training, pruning, fine-tuning, weight modification, inference, or capability benchmarking.
- Weight statistics and matrix structure do not establish intelligence retention.
- Percentiles/outlier values and low-rank spectrum are sample/approximation based as documented.
- Compression speed depends on Colab hardware; peak memory was not instrumented.
- No parameter redundancy observation by itself proves safe pruning.
