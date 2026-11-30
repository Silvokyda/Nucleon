# NUC-001 notes

## Initialization

- Status: planned; no model/runtime artifacts acquired and no inference executed.
- Candidate settings are in `config.json`; all targets are unmeasured.
- The laptop had approximately 3.59 GB free on C: when initialized. Recheck before acquiring anything.
- Python launcher `py` works in the observed environment; the `python` command is a broken Microsoft Store alias. CMake is not on PATH.

## Run log

Append dated entries for artifact provenance, deviations, issues, and observations. Put measured values in a run-specific copy of `results/result-template.json`, not in this initialization note.

## 2026-11-30 — Acquisition gate check

- C: had 3,716,489,216 bytes free (about 3.46 GiB), below the required 10,000,000,000-byte minimum. No files were downloaded.
- Hugging Face metadata verified the selected model file at repository revision `898fbebea59d00726d5c94f820cca987ebe29c42`, size 484,220,000 bytes, declared Apache-2.0 license, and published SHA-256 `7af3fdf842f87b24672f8a7f1dd50404043f0bfb71093ff91c31d2b49df4631d`. The local artifact has not been acquired or hashed.
- The user approved llama.cpp b12774 Windows x64 CPU as the experimental runtime and accepted its prerelease status. The archive is 25,288,075 bytes and publishes SHA-256 `44b70b20f3374eec3d16a002beceefef33cc3565678caeb3eea5f6cacba61836`; its source URL and provenance are in `artifact-manifest.json`. Extracted size is not published and the archive has not been inspected.
- The latest stable llama.cpp tag is v1.1.0, but its release has no Windows x64 CPU binary asset; its linked b12774 build is marked prerelease.
- Runtime help inspection, script compatibility, inference, offline validation, and performance measurement remain pending. No runtime was executed.
- Smoke prompts and initial decoding/reasoning settings are prepared in `smoke-prompts.json`; verify template and option behavior against the selected runtime before running.
- After the read-only storage audit, C: had 3,538,604,032 bytes free. This is 6,461,395,968 bytes below the 10,000,000,000-byte download gate. Expected model plus runtime archive transfer is 509,508,075 bytes; the runtime's extracted size is not published. No audited cache/build files were changed or removed.
- The user then explicitly requested cache cleanup. Removed only `C:\Users\silvance\.gradle\caches` (the audited 18.11 GB Gradle cache directory); no other cache or temporary directory was touched. The exact path was verified before deletion and absent afterward. The latest C: reading is 21,602,140,160 bytes free, exceeding the 10 GB gate. Artifact downloads are still pending separate approval.
