# Research workspace

Use this area for exploratory literature notes, analyses, and prototype studies that are not yet controlled experiments. Label hypotheses and literature-reported results. Move reproducible claims into `experiments/` with fixed configs and provenance.

- `notebooks/`: exploratory notebooks; keep raw data and model artifacts out of Git.
- `compression/`: compression method notes and small reproducible prototypes.
- `architectures/`: model architecture investigations.

`notebooks/qwen3_0_6b_architecture_inspection.ipynb` is an optional Google Colab inspection of the original Qwen3-0.6B configuration and safetensors. It pins the original model revision and verifies the downloaded checkpoint checksum in Colab. It is separate from NUC-001 and produces no laptop/mobile performance measurements.

Follow [AGENTS.md](../AGENTS.md) and cite sources in durable notes.
