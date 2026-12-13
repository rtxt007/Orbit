# Local architecture and implementation boundaries

```mermaid
flowchart TB
  UI[Native SwiftUI workspace / approvals / live view / takeover] --> Engine[Actor controller + write-ahead checkpoint]
  Engine --> Model[Native LocalModel interface]
  Model --> MLX[MLX VLM + verified local weights]
  Model --> Diagnostic[Fixed file check / optional Apple text baseline]
  Engine --> Computer[Computer interface]
  Computer --> Files[Native files diagnostic]
  Computer --> RFB[Local framebuffer / input adapter]
  Computer --> GuestRPC[Local guest command / file bridge]
  RFB --> QEMU[Embedded QEMU interpreter in app thread]
  GuestRPC --> QEMU
  QEMU --> Linux[Linux + Xorg / Openbox / Firefox / files / terminal]
```

This is the implemented source wiring, not evidence that the composed iPhone system has executed. The shared Swift core has compiled and passed tests on local Linux Docker; the separate Linux guest component has booted locally. iOS/MLX compilation and physical-device results remain absent.

The iOS process owns both inference and the computer. There is no inference server URL, remote desktop host setting, embedded webview replacement, or hosted runtime. Hosted macOS builds the app. The Linux guest has user-mode outbound networking for its own browser. Runtime binaries enter only at build time; model weights and guest rootfs are local data.

`AgentEngine` observes, asks a pluggable model for one typed decision, validates the tool, checks approval/grant scope, records the proposed in-flight action durably, dispatches, observes again and returns to the model. Step budget is 30 by default. Each first action, including reads, requires approval. Standing grants match exact computer/goal/tool/arguments and expire; success counts never create a grant. A stale observed revision invalidates approval. A screenshot revision detects visible changes, not every invisible guest filesystem/network change; the system does not claim transactional control of the whole world.

Takeover/pause increments a generation counter. A model result arriving from an earlier generation cannot dispatch. An already-dispatched action may finish and cannot be rolled back; manual controls remain disabled while it is in flight. The native file diagnostic prohibits overwriting and escaping its sandbox. The guest file bridge confines file paths to `/home/orbit` and prohibits overwriting; explicit commands run as user `orbit` inside Linux and can have arbitrary guest side effects. No command runs in the host shell.

Checkpoints are atomic, locally protected files and include goals, approvals/actions/results/preferences; they are user data. On relaunch, approvals are discarded. A persisted in-flight action becomes uncertain and is never replayed automatically. The user inspects effects before acknowledging and resuming. Restored goals need their original computer/model; model KV memory is rebuilt, not represented as a persistent learned state. These are controller checkpoints, not saved VM memory snapshots. After termination Linux boots its persistent disk again, potentially with journal recovery; exact suspended-VM state recovery is not implemented.

Approved memory is editable/deletable context only. A reviewed procedure saves exact recorded actions with their original computer; replay still passes through observation/approval and stops for final inspection. It does not generalize from a few examples, train weights, or turn a success into standing trust. Generalized parameterized procedures and robust adaptation are future work.

The background CPU experiment uses a user-started `BGContinuedProcessingTask` with real bounded hashing work, actual progress, expiration handling and persisted samples. It tests scheduling separately. The current app pauses agent and guest CPU on background and resumes only the guest CPU when foregrounded; agent decisions require explicit resume. There is no background GPU entitlement. Running guest+inference after Home Screen is an open milestone with signing, GPU, memory and browser-lifecycle questions. Force-close stops work. See [Apple's continued-processing documentation](https://developer.apple.com/documentation/backgroundtasks/performing-long-running-tasks-on-ios-and-ipados).

The RFB implementation supports 3.8, raw rectangles, Unicode keysyms, click and wheel events with bounded dimensions/packet sizes. It requests full updates and does not expose the guest clipboard to iOS. QMP controls stop/cont/powerdown. The serial bridge validates a per-boot nonce and request ID. This minimal transport has no audio, accelerated display, drag, modifier-key UI, multi-display, or saved VM snapshot implementation; those are concrete capability gaps, not hidden remote fallbacks.
