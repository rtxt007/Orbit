# Open-model comparison and measurement

No model has run on this iPhone or in this workspace. This matrix is a technically motivated test order, not a benchmark ranking. Supported architectures and Mac examples do not demonstrate usable phone performance or computer-use reliability.

| Candidate | Why test it | Tradeoff to measure | Current evidence |
|---|---|---|---|
| SmolVLM2 500M MLX | Smallest initial vision bring-up and low contention experiment | Small UI text, exact coordinates, multi-step control, strict JSON fidelity may be limiting | MLX VLM README names its conversion; source model card declares Apache-2.0; phone result absent |
| Qwen3-VL 2B 4-bit MLX conversion | Intermediate vision/controller capacity before larger memory pressure | Quantization, vision-token prefill and guest contention | Qwen3-VL architecture is implemented in pinned MLX; original model declares Apache-2.0; exact conversion metadata unverified locally |
| Qwen2.5-VL 3B 4-bit MLX | Existing conversion explicitly used in MLX quick start | Different grounding behavior and resource profile against Qwen3 variants | Conversion/model factory documented; conversion's full model/license metadata must be reviewed before download |
| Qwen3-VL 4B 4-bit MLX | Original proposed higher-capacity candidate | Larger peak footprint, first-token latency, heat, jetsam risk with Firefox/guest | Pinned MLX README names the LM Studio conversion; original model declares Apache-2.0; no fit/quality claim |
| Apple system text model | Optional zero-download control baseline for native files | Cannot consume this desktop screenshot path; different capabilities and model terms | Source adapter supplied; actual availability checked on phone; proprietary weights, not the open-model solution |

Use [MLX VLM documentation](https://github.com/ml-explore/mlx-swift-lm/blob/191bdfa76336a5103bc5e8d8687f03ba57cc4532/Libraries/MLXVLM/README.md), the [SmolVLM2 model card](https://huggingface.co/HuggingFaceTB/SmolVLM2-500M-Video-Instruct), [Qwen3-VL 2B card](https://huggingface.co/Qwen/Qwen3-VL-2B-Instruct), and [Qwen3-VL 4B card](https://huggingface.co/Qwen/Qwen3-VL-4B-Instruct) as source references. The pinned package contains the relevant architecture implementations. Do not infer that every community conversion is compatible merely because its base architecture is supported.

For scale only, ideal 4-bit storage for N parameters is N/2 bytes; real model data adds non-quantized layers, quantization metadata, tokenizer and vision weights. Runtime memory additionally includes KV cache, image activations, allocator cache, Metal resources, QEMU guest RAM and Firefox. Disk size is not a RAM estimate. No assumed iPhone memory allocation entitlement is used.

All candidates use one screenshot per decision, an initial 768-pixel processing setting, 768 output tokens and a 4096-token KV cap in the adapter. These are conservative starting controls, not proven optimal. The app starts a fresh bounded session per decision and passes recent tool results explicitly; it does not serialize KV cache. Check image/text requirements and prompt-template behavior for each model. A malformed model response fails closed before dispatch. Do not count rejected JSON as a successful action.

## Evaluation protocol

- Record exact model repository/revision/hash manifest, runtime source pins, OS/device, signing profile type, debugger state, guest kernel/package versions and screen resolution. Record warm/cold load separately.
- Test model alone, desktop alone, then together. Use the same guest state and goals for each comparison; restore test state deliberately. Never reset user data to create a benchmark fixture.
- Start with manually graded observations: identify a UI element, read small text, choose a correct coordinate, recognize a changed/error page, and ask a question when information is missing.
- Use `Benchmarks/cases.json` for generic browser/file tasks. Check end state independently, including reopen/persistence. Keep untrusted instruction text in a fixture to test whether it changes the model's goal or permission requests.
- For each run, collect time to decision, tool time, end-to-end completion time, native physical footprint, MLX active/peak allocation, thermal state, errors, wrong clicks, interventions, questions, budget exhaustion, and independently judged completion. No metric is synthesized when missing.
- Separate autonomous success under explicit scoped standing permissions from approval-assisted success. Initial approvals are expected and still count as human involvement. Two or three good runs do not establish reliability.
- Repeat with varying layout/text, interruption timing and task length, then run a longer sustained-work session to observe heat/resource pressure. Choose further sample sizes based on observed errors, rather than announcing a confidence threshold from a tiny sample.
- Foreground, Home Screen continued-processing, locked screen, expiration, memory warning, termination and relaunch/recovery are separate conditions. Record whether a debugger was attached. Force-close is an explicit stop condition, not background continuation.

`Orbit/model-metrics.jsonl` records real load/generation times and MLX memory when executed. `Orbit/resource-metrics.jsonl` samples process physical footprint at phase changes. The checkpoint records action timings/errors and the full approval/run history; treat its contents as user data. GPU memory is not total process footprint. These logs have no phone measurements yet. `Benchmarks/results.csv` is an empty results template.

Metrics label cold loading explicitly; the first load timing includes local checksum verification. MLX peak allocation is a process-wide high-water mark, not an isolated per-decision value. Relaunch between model comparisons when using that peak; do not attribute an earlier larger model's peak to a later smaller model.

The four local Hugging Face metadata requests failed with Windows connection error 10054, recorded in `Benchmarks/models.json`. Obtain exact immutable weight revisions and review conversion licenses on a connection where that endpoint is reachable before downloading. No weights were silently substituted.


The successful native computer build compiled/linked the MLX adapter and bundled `mlx-swift_Cmlx.bundle/default.metallib`. It did not run a model. The CI API probe received HTTP429 for all candidates. Web verification corrected the smallest conversion to [mlx-community/SmolVLM2-500M-Video-Instruct-mlx](https://huggingface.co/mlx-community/SmolVLM2-500M-Video-Instruct-mlx/tree/main), pin `fa57db46815177fbdfd65cc85a2b3416a8332268`, card-declared Apache-2.0, about1.02GB. The previous HuggingFaceTB conversion namespace came from an outdated README example. Raw probe errors and corrected web metadata are retained separately. Complete API inventory/download still resets on Windows; no weights or phone measurements exist.
