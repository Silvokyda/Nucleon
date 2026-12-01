# NUC-001 offline run summary

- Run ID: 20261201-111155-829
- Runner status: completed_with_errors; post-run reconciliation: raw_outputs_split_and_benchmark_samples_reconciled_with_measurement_gaps.
- The 18 runner errors were empty-stderr timing-parser errors after child output capture, not evidence that the model or benchmark processes failed. Their exact CLI exit codes were not serialized and remain unavailable.
- Manual offline confirmation recorded: True; both executables were invoked with --offline.
- Adapter/default-route snapshots are observations only and do not establish whether requests were attempted; request-level monitoring was unavailable.
- Model file storage: 484220000 bytes (484.22 MB decimal). Local artifact hashes were verified at run start.

## Smoke prompts

Six smoke prompt invocations produced captured output. The generated text is extracted into per-prompt model-output files; original stdout and stderr captures remain unchanged. These prompts are functionality checks, not an intelligence score.

- general-knowledge: output split True; generated text: experiments/NUC-001/results/run-20261201-111155-829/smoke/general-knowledge.model-output.txt; raw stdout: experiments/NUC-001/results/run-20261201-111155-829/smoke/general-knowledge.stdout.txt.
- arithmetic: output split True; generated text: experiments/NUC-001/results/run-20261201-111155-829/smoke/arithmetic.model-output.txt; raw stdout: experiments/NUC-001/results/run-20261201-111155-829/smoke/arithmetic.stdout.txt.
- logical-reasoning: output split True; generated text: experiments/NUC-001/results/run-20261201-111155-829/smoke/logical-reasoning.model-output.txt; raw stdout: experiments/NUC-001/results/run-20261201-111155-829/smoke/logical-reasoning.stdout.txt.
- basic-coding: output split True; generated text: experiments/NUC-001/results/run-20261201-111155-829/smoke/basic-coding.model-output.txt; raw stdout: experiments/NUC-001/results/run-20261201-111155-829/smoke/basic-coding.stdout.txt.
- instruction-following: output split True; generated text: experiments/NUC-001/results/run-20261201-111155-829/smoke/instruction-following.model-output.txt; raw stdout: experiments/NUC-001/results/run-20261201-111155-829/smoke/instruction-following.stdout.txt.
- kiswahili: output split True; generated text: experiments/NUC-001/results/run-20261201-111155-829/smoke/kiswahili.model-output.txt; raw stdout: experiments/NUC-001/results/run-20261201-111155-829/smoke/kiswahili.stdout.txt.

## CPU thread benchmark

| Threads | Prompt processing mean (tokens/s) | Prompt sample SD | Generation mean (tokens/s) | Generation sample SD | llama-bench peak working set (MiB) |
|---:|---:|---:|---:|---:|---:|
| 1 | 29.2521 | 2.0405 | 9.5459 | 0.5363 | 741.51 |
| 2 | 67.6664 | 0.785 | 16.872 | 1.0669 | 742.04 |
| 4 | 97.4106 | 14.9283 | 28.8691 | 9.6745 | 743.04 |
| 8 | 145.8677 | 12.2776 | 28.7954 | 6.1798 | 745.12 |

llama-bench values use its three recorded samples per operation and are the primary comparable throughput results. CLI profile banner rates are retained separately in results.json; they use the interactive chat prompt and are not substituted for llama-bench rates.

## Missing measurements and limitations

- Model loading time: unavailable; no parseable load-time metric was emitted in the captured CLI output.
- Exact time to first token: unavailable. The runner's first-stdout-byte proxy was not serialized after the parser exception.
- Interactive llama-cli peak working set: unavailable for the same serialization reason. The table reports only llama-bench process WorkingSet64 peaks sampled every 25 ms.
- Energy and thermal throttling: unavailable.
- Network request attempts were not monitored. Manual disconnection was self-confirmed; adapter and route observations are not proof of no requests.
- The original-precision capability baseline has not been established. No intelligence-retention or equivalence claim is made.

