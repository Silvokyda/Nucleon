# Roadmap

This roadmap is an ordered research direction, not a claim that later phases are funded or scheduled.

1. **Establish reproducible offline inference.** Run NUC-001 and verify zero network dependency.
2. **Understand model internals.** NUC-002 is initialized to inspect the pinned original Qwen3-0.6B architecture, tensor layout, weight statistics, lossless compression, and approximate matrix structure in Colab. Initialization is not a completed measurement; see `experiments/NUC-002/` and its timestamped Colab outputs when available.
3. **Establish capability baselines.** NUC-003 will select valid evaluations and run an original-precision reference. Do not infer capability or retention from NUC-002 weight statistics.
4. **Investigate compression.** Compare quantization, pruning, distillation, and related methods against the reference.
5. **Evaluate on the OPPO A77s.** Measure mobile resource use and thermal behavior.
6. **Build a Flutter reference application.** Only after a reliable mobile runtime path is established.
7. **Extract a reusable native runtime.** Define a small, stable runtime boundary from demonstrated needs.
8. **Develop developer SDKs.** Flutter and React Native are initial directions; Python may support research tooling.
9. **Explore offline model packaging.** Handle manifests, compatibility, integrity, storage, and licensing.
10. **Investigate original efficient architectures.** Pursue only where evidence and baselines justify it.

Phase transitions should be informed by `docs/DECISION_LOG.md` and recorded experiment results.
