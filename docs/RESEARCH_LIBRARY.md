# Research library

This is a reading map, not a claim that the listed techniques have been implemented or independently validated in Nucleon. Papers propose methods and report results within their own settings; those results do not transfer automatically to our devices or tasks.

## Foundational areas

| Area | Questions to study |
|---|---|
| Neural network fundamentals | Optimization, generalization, parameterization, scaling, and the relationship between capacity and data. |
| Transformer internals | Attention, feed-forward blocks, normalization, residual paths, positional information, and inference-time cost. |
| Tokenization and embeddings | Vocabulary design, token/byte trade-offs, sequence length, embedding tables, and multilingual effects. |
| Information theory and entropy | Coding, compression bounds, predictive information, and when model loss is or is not useful compression. |

## Efficiency and alternative computation

| Area | Research questions |
|---|---|
| Quantization | Weight and activation precision, calibration, hardware kernels, quality/resource trade-offs. |
| Pruning | Structured versus unstructured sparsity, retraining, and whether target hardware benefits. |
| Knowledge distillation | Teacher/student objectives, data dependence, and which capabilities transfer. |
| Weight sharing | Parameter tying and codebook methods; storage savings versus runtime overhead. |
| Low-rank decomposition | Rank selection and factorization cost at target dimensions. |
| Sparse neural architectures | Routing, sparsity patterns, and actual memory bandwidth/computation on edge devices. |
| Mixture of Experts | Conditional computation, routing overhead, active versus total parameters, and memory residency. |
| Adaptive computation | Allocate compute by input difficulty while preserving predictable latency. |
| Recurrent computation | State reuse, sequence scaling, and long-range information behavior. |
| Test-time reasoning | Additional inference compute, quality gains, latency, and energy cost. |
| Persistent local memory | Privacy, storage, retrieval, update policy, and measurable benefits without remote services. |
| Native inference optimization | Quantized kernels, SIMD, threading, memory mapping, cache behavior, thermal limits. |
| Alternative neural architectures | Recurrent/state-space and other designs compared under equal device and evaluation constraints. |

## Foundational references

- Vaswani et al., [Attention Is All You Need](https://arxiv.org/abs/1706.03762) — transformer architecture.
- Delétang et al., [Language Modeling Is Compression](https://arxiv.org/abs/2309.10668) — connections between prediction and compression.
- Han et al., [Deep Compression](https://arxiv.org/abs/1510.00149) — pruning, quantization, and coding.
- Hinton et al., [Knowledge Distillation](https://arxiv.org/abs/1503.02531) — transferring behavior from teacher models.
- Ma et al., [The Era of 1-bit LLMs](https://arxiv.org/abs/2402.17764) — BitNet b1.58 work; results require independent replication in our context.
- DeepSeek-AI, [DeepSeek-V3](https://arxiv.org/abs/2412.19437) — large-scale MoE system report.
- DeepSeek-AI, [DeepSeek-R1](https://arxiv.org/abs/2501.12948) — reasoning training report.
- Ha et al., [HyperNetworks](https://arxiv.org/abs/1609.09106) — networks that generate network weights.
- Gu and Dao, [Mamba](https://arxiv.org/abs/2312.00752) — selective state-space sequence model.
- Dao et al., [FlashAttention](https://arxiv.org/abs/2205.14135) — IO-aware exact attention algorithm.
- [llama.cpp](https://github.com/ggml-org/llama.cpp) — local inference engine and runtime project.
- [LM Evaluation Harness](https://github.com/EleutherAI/lm-evaluation-harness) — evaluation framework.
- [Hugging Face](https://huggingface.co/) — model and dataset hosting ecosystem; verify each artifact's license and provenance individually.

## Reading and evidence practice

For each method, record the paper version, task/data, model scale, baseline, hardware, metric, uncertainty, and code/artifact availability. Separate authors' claims from independently reproduced findings. Track follow-up evidence in experiment notes and the decision log.
