# Roadmap

This roadmap is an ordered research direction, not a claim that later phases are funded or scheduled.

1. **Establish reproducible offline inference.** NUC-001's initial run is complete, but its documented network-observation gap means zero network dependency is not yet fully verified.
2. **Understand model internals.** NUC-002's first Colab run (`20261201T120938Z`) is archived with provenance and reviewed findings in `experiments/NUC-002/`. Tensor statistics and matrix approximations are descriptive and make no capability or retention claim. Four follow-up lossless-compression questions are defined but not yet run.
3. **Establish capability baselines.** NUC-003 is prepared to measure the pinned original BF16 checkpoint under a frozen evaluation protocol. It has not been executed; freeze evaluation datasets, versions, licenses, prompts, scoring, and runtime conditions before acquisition or evaluation. Do not infer capability or retention from NUC-002 weight statistics.
4. **Investigate compression.** After NUC-003 establishes the original-precision reference, compare compression candidates against it under matched evaluation conditions. The NUC-002 follow-up plan is separate descriptive lossless-storage work and is not evidence of capability retention.
5. **Evaluate on the OPPO A77s.** Measure mobile resource use and thermal behavior.
6. **Build a Flutter reference application.** Only after a reliable mobile runtime path is established.
7. **Extract a reusable native runtime.** Define a small, stable runtime boundary from demonstrated needs.
8. **Develop developer SDKs.** Flutter and React Native are initial directions; Python may support research tooling.
9. **Explore offline model packaging.** Handle manifests, compatibility, integrity, storage, and licensing.
10. **Investigate original efficient architectures.** Pursue only where evidence and baselines justify it.

Phase transitions should be informed by `docs/DECISION_LOG.md` and recorded experiment results.
