# Verification record — 13 December 2026

## Executed

- The owner authorized public source publication and free macOS builds. [Repository](https://github.com/rtxt007/Orbit) created and source uploaded. **18 shared XCTest cases also passed on actual macOS/Xcode26.6, Apple Swift6.3.3**, with raw toolchain/core evidence in `CI/`. This is still not iOS app execution.
- [Guest CI run](https://github.com/rtxt007/Orbit/actions/runs/49116832283) passed: all portable tests on Linux, image/rootfs generation and boot artifact upload. Earlier runs exposed optional gzip redirection and root-only initramfs export permissions; both were corrected. The downloaded CI kernel matches the locally tested kernel; initramfs rebuild hash is recorded separately.
- The first native app compiler check exposed an overly broad source ZIP filter that omitted `App/Runtime`, plus a collision between the core `Observation` type and Apple's Observation module. The filter now excludes only root `Runtime` binaries and has a passing source-content regression test. Core type renamed to `ComputerObservation`; all18 core tests passed again on Linux. Native app rerun is still needed. A dependency macro trust blocker was resolved by a direct local tokenizer adapter, with upstream MIT attribution, rather than adding a global macro-validation bypass.

- **18 shared Swift XCTest cases passed** after actual compilation under official Swift 6.2.4 on local Linux Docker. The first run exposed a real symlink-parent escape; it was fixed and rerun. A later real serial test exposed queued response carry-over; the decoder/correlation fix has passing regression coverage. Latest raw output: `CORE-TESTS.txt`. This is shared-core execution, not Apple SDK/UI compilation.
- Native app and MLX adapter Swift grammar parsed successfully; the actual optional MLX package manifest type-checked/evaluated with Swift Package Manager. `SWIFT-SYNTAX.txt` records the result. Apple framework types, Metal compilation and package binary linking remain unverified.
- Public upstream source inspection: pinned UTM, MLX LM and Tokenizers manifests/interfaces.
- Official interpreter-only UTM SE IPA downloaded, SHA256 matched to the release's published digest. Actual archive parsed without execution: 56 framework binaries all arm64/iOS-device, expected QEMU entry-point symbol names, 123 qemu data resources, no symlinks, and no missing bundled `@rpath` dependency file paths in the complete artifact. Full details: `RUNTIME-ARTIFACT.json`.
- Portable Python suite now has **12 tests, 11 passed and 1 skipped** on Windows, including the source-archive regression. Tests exercise real guest-service file create/reopen, overwrite refusal, size/UTF-8/path/nonce/tool validation, command-dispatch isolation and build input guards. Symlink escape test skipped because this Windows execution did not have symlink privilege. Earlier Linux CI ran the complete then-current suite including symlink successfully.
- Initial Windows-only `os.geteuid` failure corrected; suite rerun successfully. No Linux guest command was executed on the Windows host; the command forwarding test injects a controlled runner.
- Guest bridge tests also executed inside Linux: **7/7 passed**, including symlink escape validation.
- Docker Desktop was started with approval. The real Alpine desktop image and raw rootfs/kernel/initramfs data now build on this Windows computer. Build/boot tests found and corrected Docker-managed file writes, missing device startup and root remount/container-marker setup. Current data is version 2; version 1 is superseded.
- The real guest booted locally under Linux QEMU with a writable root, DHCP, Xorg/Openbox/xterm, guest command execution, exact file create/reopen, and RFB capture. Firefox reported its real ESR version and a live framebuffer visibly showed the controlled browser page. This is a developer component test on Windows Docker, **not UTM SE/iOS execution**. The latest automated browser/form harness result and screenshots are recorded separately; visual evidence does not establish phone performance.
- **Controlled input/result visibly passed:** the final RFB mouse/key run shows `copper kite` in the field and `Saved locally: copper kite` after clicking the page button. Before/click/type/result images and raw logs are in [GuestSmoke](GuestSmoke). Earlier fast events produced an empty field. The successful run used framebuffer readiness, one-second pointer dwell, 150ms key dwell and explicit settling; the native source now uses the same conservative event pacing. This is a manually graded component pass, not an automated semantic assertion, an AI-driven task, or a phone speed/reliability measurement.
- Runtime staging actually executed with real version-2 kernel/initramfs input: **49 retained framework bundles** plus firmware and boot data. This validates staging, not dynamic loading.
- Semantic color assets and original app icon generated. Design board rendered with headless Edge and visually inspected. The design board is a HTML fixture rendering, not a native screenshot.
- Local project/package/workflow/source review and portable format/link/token checks are recorded in `SOURCE-CHECKS.json` after the final packaging pass.
- Public repository creation, source commits and workflow dispatch occurred only after explicit user authorization. No Apple credentials or model weights were published.

## Authored, not executed on iOS

- The passing shared Swift suite covers file round trip with both approvals, stale observations, denial, delayed-inference takeover/cancellation, write-ahead failure, in-flight recovery, budget, file boundaries, exact/expiring grants, malformed model JSON, procedures, checkpoint round trip, RFB encoding/framebuffer bounds, and stale serial reply correlation. The same core has not yet run inside the iOS app.
- Native project generation and device builds for foundation/open-model/computer profiles.
- MLX package resolution, local-weight checksum verification on phone, model loading, image-conditioned decisions and metrics.
- iOS QEMU dynamic loading/local ports, embedded Linux boot, graphical rendering, serial bridge, live display and manual takeover. Local Linux component results do not replace these checks.
- Apple model inference/availability on the user's phone.
- Background CPU task scheduling, progress, expiration, Home Screen work and relaunch recovery on the phone.
- Signing/re-signing, nested framework provisioning, physical installation, VoiceOver, Dynamic Type rendering, dark appearance rendering and Reduced Motion on iOS.

## Actual limitations and errors

- The Windows host lacks Apple's SDK/Xcode; XcodeBuildMCP simulator inventory failed because `xcrun` is unavailable. Docker now provides a working Linux Swift compiler and the shared suite passes. There is still no iOS `.app`, signed/unsigned Orbit `.ipa`, Apple-SDK build result or physical-phone screenshot.
- WSL originally showed only Docker Desktop and no running engine; Docker was subsequently started and used successfully. Guest data/component testing is now available locally.
- Four Hugging Face metadata requests failed with a connection reset even in approved external network execution. Errors are recorded in `Benchmarks/models.json`; exact weight revisions/licenses must still be resolved before a weight download. No model weights or fabricated benchmark scores are included.
- UTM artifact bytes and staging have been checked. The guest/control protocol has executed under a separate Linux QEMU harness; the iOS dynamic loader, UTM SE interpreter behavior and interaction with iOS memory limits are untested. VNC strings in an iOS binary are not execution evidence.
- The entire model+computer agent loop has not executed. The first feasibility milestone therefore remains **unproven**, despite a substantive source foundation and concrete build inputs.
- Pointer/key timing is an initial experimental setting. It adds real latency, and iOS interpreter scheduling may require different pacing. The native adapter's packet source has been parsed but its Apple networking/input path has not executed. Local success with controlled content cannot establish arbitrary-site reliability.

## Next gate

Collect the current macOS builds, fix actual compiler results and build the computer profile using successful guest run49116832283. Publication/free build authorization is already granted; do not request it again. User signing stays local in the official Windows installer, after a real IPA exists.

The current app intentionally pauses the agent and guest CPU on background. The CPU-only continued-processing check is separate. Background guest+model continuation, GPU entitlement eligibility and long-running reliability are unresolved experiments, not supported claims.
