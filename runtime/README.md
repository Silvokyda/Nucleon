# Runtime

NUC-001 uses the user-approved llama.cpp `b12774` precompiled Windows x64 CPU prerelease (commit `171527522610996f5f0acf12334e185156ca8f44`). The pinned archive URL, size, architecture, prerelease status, published and local SHA-256 verification, and extracted file size are recorded in `experiments/NUC-001/artifact-manifest.json`. The archive is kept under ignored `runtime/downloads/`; the required executables and DLLs are under ignored `runtime/bin/`. The upstream llama.cpp MIT license and bundled LLVM OpenMP license notice are preserved under `runtime/licenses/`.

Both `llama-cli.exe --help` and `llama-bench.exe --help` exited successfully; full help snapshots for b12774 are saved under `experiments/NUC-001/results/`. Their version output identifies build 12774, commit `171527522`, Clang 22.1.8, Windows x86_64. Supported runtime options were inspected before configuring scripts. See `scripts/run-inference.ps1` and `scripts/run-benchmark.ps1` for explicit offline CPU settings; neither script downloads files.

Inference remains pending until the user manually disconnects network access. This is required for the controlled offline verification; the assistant will not disable networking. Use `scripts/run-nuc001-offline.ps1` for the offline run; runtime binaries are excluded from Git.
