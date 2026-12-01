# Research workspace

Use this area for exploratory literature notes, analyses, and prototype studies that are not yet controlled experiments. Label hypotheses and literature-reported results. Move reproducible claims into `experiments/` with fixed configs and provenance.

See [JOURNAL.md](JOURNAL.md) for dated experiment findings and follow-up direction.

- `notebooks/`: exploratory notebooks; keep raw data and model artifacts out of Git.
- `compression/`: compression method notes and small reproducible prototypes.
- `architectures/`: model architecture investigations.

`notebooks/qwen3_0_6b_architecture_inspection.ipynb` is the executed Colab notebook synchronized for NUC-002 run `20261201T120938Z`. It preserves the completed run outputs and deterministic bounded sampler, while the checkpoint-acquisition source flag is reset to `False` by default. The original checkpoint remains Colab-only. The notebook is separate from NUC-001 and produces no laptop/mobile performance measurements.

Follow [AGENTS.md](../AGENTS.md) and cite sources in durable notes.
