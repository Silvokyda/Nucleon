# Roadmap

This roadmap is an ordered research direction, not a claim that later phases are funded or scheduled.

1. **Establish reproducible offline inference.** Run NUC-001 and verify zero network dependency.
2. **Understand model internals.** Inspect architecture, tensor layout, tokenizer, and learned weights.
3. **Establish capability baselines.** Select valid evaluations and run an original-precision reference.
4. **Investigate compression.** Compare quantization, pruning, distillation, and related methods against the reference.
5. **Evaluate on the OPPO A77s.** Measure mobile resource use and thermal behavior.
6. **Build a Flutter reference application.** Only after a reliable mobile runtime path is established.
7. **Extract a reusable native runtime.** Define a small, stable runtime boundary from demonstrated needs.
8. **Develop developer SDKs.** Flutter and React Native are initial directions; Python may support research tooling.
9. **Explore offline model packaging.** Handle manifests, compatibility, integrity, storage, and licensing.
10. **Investigate original efficient architectures.** Pursue only where evidence and baselines justify it.

Phase transitions should be informed by `docs/DECISION_LOG.md` and recorded experiment results.
