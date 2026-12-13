# Dependencies, design references and provenance

Original Orbit source is offered under the repository MIT license. That license does **not** relabel upstream software or model weights. No upstream runtime or model weights are included in the source archive.

| Component | Selected source / pin | Scope and license evidence |
|---|---|---|
| Native UI and controller | This repository | Original Swift/Objective-C/Python/HTML source |
| MLX Swift LM | `191bdfa76336a5103bc5e8d8687f03ba57cc4532` | [MIT upstream](https://github.com/ml-explore/mlx-swift-lm); VLM, common runtime, local tokenizer bridge; optional iOS 27 Foundation Models integration trait disabled |
| MLX Swift | exact `0.33.1` | [Upstream](https://github.com/ml-explore/mlx-swift); native Apple GPU runtime |
| Swift Transformers | `bd29696aa427a913812c7ef5cb03874633b04bfa` | [Apache-2.0 upstream](https://github.com/huggingface/swift-transformers); Tokenizers product, manifest inspected; transitive dependencies resolved on macOS |
| UTM SE | v5.0.9-2 / `3d4b8d8cb1ce93a8b1a9610695c12487685f0c15` | [UTM](https://github.com/utmapp/UTM); frontend Apache-2.0; bundled QEMU/SPICE and other dependencies have separate GPL/LGPL/other terms |
| Alpine guest | `alpine:3.25.0` + build-time package inventory | [Alpine](https://alpinelinux.org/downloads/); Linux, Xorg, Firefox ESR and tools carry their respective licenses; capture exact packages/digest at build |
| Open weights | Selected separately, exact revision + checksum manifest required | Read each conversion and base model card/license; open weights are not automatically a uniform software license |
| UI reference | UICapsule Dynamic AI Composer | [Reference](https://www.uicapsule.com/ui/dynamic-ai-composer); actual plugin search/details used for design study; no React component code or runtime installed/copied |

The native QEMU bridge is new integration source written against the observed UTM entry points; it is not a wholesale copy of UTM frontend source. The downloaded UTM IPA is retained only in temporary `work/` for artifact inspection. Runtime staging preserves available acknowledgement resources and records provenance. Before redistributing a binary with runtime/guest components, assemble the complete corresponding-source and notice inventory for the exact artifacts. The current source ZIP is not a claim of finished third-party binary distribution compliance.

## Runtime selection

UTM SE provides a concrete interpreter-only iOS artifact that can be byte-inspected now, without requiring a JIT enabler or an unproven entitlement. Its performance with a current browser is unknown. UTM full JIT needs separate OS/device/enabler compatibility and matching engine integration, and is not silently enabled. iPhone hardware virtualization is not assumed.

[Kernarium](https://github.com/imxieyi/Kernarium) is a promising alternative with a different user-mode Linux architecture, but its generic Linux desktop app is early; it is not treated as a finished substitute. [OpenMinis](https://github.com/OpenMinis/OpenMinis) is a useful on-device shell/agent reference but does not establish the requested complete graphical computer or local inference. [mobileLLM](https://github.com/nanguoyu/mobileLLM) has useful native inference ideas, while its OpenSandbox execution is separate-host. [CUA](https://github.com/trycua/cua) includes useful computer infrastructure but its iOS client is not evidence of a local iPhone VM, and its components do not all have the same license. None is used as a hidden remote runtime.

## Primary platform references

- [UTM iOS install/signing constraints](https://docs.getutm.app/installation/ios/)
- [Pinned UTM iOS development guide](https://github.com/utmapp/UTM/blob/3d4b8d8cb1ce93a8b1a9610695c12487685f0c15/Documentation/iOSDevelopment.md)
- [Apple continued background processing](https://developer.apple.com/documentation/backgroundtasks/performing-long-running-tasks-on-ios-and-ipados)
- [Apple on-device text model capabilities](https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models)
- [GitHub standard runners and usage](https://docs.github.com/en/actions/reference/runners/github-hosted-runners)
- [Current Windows AltStore installation](https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows)

Research inspected on 13 December 2026. Relevant upstream interfaces, runner images and installation steps can change; preserve pins and actual build evidence when updating.
