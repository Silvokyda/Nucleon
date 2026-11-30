# Runtime

The first experiment uses a compatible precompiled Windows CPU release of llama.cpp; no source build or binary is included. Place local `llama-cli.exe` and `llama-bench.exe` under ignored `runtime/bin/` after verifying release provenance, command help, and disk requirements.

The scripts use `llama-cli.exe -m MODEL -c CONTEXT -t THREADS -n TOKENS -p PROMPT` and `llama-bench.exe -m MODEL -p PROMPT_TOKENS -n GENERATION_TOKENS -t THREADS`, options documented in the upstream [CLI README](https://github.com/ggml-org/llama.cpp/blob/master/tools/cli/README.md) and [benchmark README](https://github.com/ggml-org/llama.cpp/blob/master/tools/llama-bench/README.md), checked on 2026-11-30. Recheck `--help` for the exact selected release before running; output formats and other options may change.

No network service or server is part of the inference path. Runtime binaries are excluded from Git and are not downloaded automatically.
