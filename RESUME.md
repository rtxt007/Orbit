# Orbit — durable continuation checkpoint

Updated 13 December 2026. Authoritative current state; earlier progress notes are superseded. Credit balance is unknown. This enables resumption without promising uninterrupted execution.

## Ownership and intent

Source paths are repository-relative. Full local workspace/owning-thread metadata and large build inputs are retained in the separate local outputs/RESUME.md checkpoint; they are intentionally omitted from this portable source handoff.

The product is a general-purpose LOCAL AI agent PLUS ITS OWN graphical computer: browser, files, terminal, potentially installed software, observation/action/check loop, live view and takeover. Form filling and newsletters are examples, not scope limits. Native open-weights inference runs outside the guest on the same phone. No remote-runtime or webview substitution.

User owns iPhone17 Pro, reports iOS27.2.1; Windows only. Personal developer installation first is acceptable. Implementation is authorized. Public Orbit source publication and free macOS build execution are now explicitly authorized and underway. Purchases, paid usage and signing-secret transfer remain unauthorized. Do not ask username or expose other repo names. Hosted macOS is compilation infrastructure only.

User accepted Orbit's warm ivory/deep ink/burnt orange/serif/native-control UI and asked for no changes. `outputs/orbit-design-preview.png` is a labeled design preview, NOT native execution. UICapsule search AND get_ui_details were actually used (Dynamic AI Composer); SwiftUI UI Patterns and relevant UI/accessibility/color/typography skills were consulted. Preserve this direction.

Initial actions require approvals; exact scoped standing grants expire. Approved preferences and reviewed procedures are explicit. A few successes do not demonstrate reliability. Home Screen continuation is an experiment; force-close stops work. Current app deliberately pauses agent/guest in background, with a separate CPU experiment.

## Source delivered

- `Sources/OrbitCore`: typed tools/decisions, strict JSON, actor observe/action/check loop, budget30, initial approval, exact grants, stale observation guards, write-ahead checkpoints, takeover/cancellation invalidation, uncertain recovery without replay, memory/procedures, real file diagnostic, RFB codec, stale guest reply correlation.
- `App`: native SwiftUI conversation, approvals, computer/live view and takeover, Library and Lab, real file inspection, truthful loading/error/unavailable states, Dynamic Type/accessibility controls, semantic light/dark assets and original icon.
- `Integrations/MLX`: real native local-weight VLM loading, streamed SHA256 verification, bounded screenshot-conditioned ChatSession, typed decisions, metrics. No server, downloaded weights or executed inference. KV state is rebuilt rather than checkpointed.
- `App/Runtime` and `App/Native`: actual QEMU dlopen/entry-point/thread launch, local RFB3.8 framebuffer/input, QMP pause/resume, virtio guest tools. Not merely protocol placeholders. Apple compilation/dynamic loading remain untested.
- `Guest`: actual Alpine Linux/Xorg/Openbox/Firefox/xterm recipe, guest-user commands, /home/orbit confined file service, controlled evaluation page. `tools`: actual guest export/pack, runtime inspection/staging, project generation, pinned model downloader and checks.
- `.github/workflows`: three native profiles on macos-26, unsigned IPA/evidence, Linux guest build. Large rootfs upload defaults off; retention1day. No workflow dispatched.

## Actual verification

| Component | Evidence and limits |
|---|---|
| Shared Swift | COMPILED/EXECUTED:18 XCTest cases pass under official Linux Swift6.2.4 Docker. Raw `Docs/CORE-TESTS.txt` and JSON. Not iOS execution. |
| Native App/MLX | Final Swift grammar and actual MLX manifest evaluation pass on Linux. NO Apple SDK typecheck, Metal linking, native UI preview or IPA. |
| Portable tests | Latest Windows11 tests:10 pass,1 symlink-privilege skip. Guest service separately7/7 Linux pass including symlink. |
| Linux computer | Real v2 disk built/booted in Linux QEMU on Windows Docker. Writable root, DHCP, Xorg/Openbox/xterm, visibly rendered Firefox fixture, guest command and exact file roundtrip, RFB1280x800 pass. NOT phone/UTM execution. |
| Input verification | PASSED by visual grading: real RFB click/type/button produces copper kite and Saved locally: copper kite in Firefox. Before/focus/type/result PNGs and raw logs saved in Docs/GuestSmoke. Slow event pacing/settling was required; phone timing remains unmeasured. |
| iOS runtime | Official UTM SE IPA hash/archive/Mach-O inspected. Actual v2 staging completed:49 retained frameworks plus firmware/kernel/initramfs. NO dynamic-loader execution. |
| Open model | Loader source exists. NO weights downloaded, model execution, hardware fit or quality measurements. HF metadata requests failed reset; no invented weight pin. |
| Phone/background | NO signing/install/physical run/VoiceOver/OS entitlement validation. CPU background probe authored, not run. Guest+model background unverified. First feasibility milestone remains UNPROVEN. |

Real bugs fixed: symlink-parent escape for nonexistent leaf; stale queued serial reply mistaken as current result; Docker marker/read-only-root setup; modern Firefox X11 title lookup. Guest v1 is superseded. Nonfatal PyXDG autostart warning remains while explicitly launched Firefox/xterm work. No VM RAM snapshot; controller/disk checkpoints only. Exact screenshot revision checks may conservatively pause animated screens; evaluate without silently weakening approval safety.

## Pins and actual saved inputs

- UTM source `3d4b8d8cb1ce93a8b1a9610695c12487685f0c15`, release v5.0.9-2. `work/UTM-SE.ipa`:237418770 bytes, verified SHA256 `cb640d26b6edf710ef2469c05d88b3a19225ff3a3169fa7a966bd2031fe10330`. Official URL and complete archive inspection in `Docs/BUILD.md` and `Docs/RUNTIME-ARTIFACT.json`.
- mlx-swift-lm `191bdfa76336a5103bc5e8d8687f03ba57cc4532`, traits disabled; MLX0.33.1; Tokenizers/swift-transformers `bd29696aa427a913812c7ef5cb03874633b04bfa`. Transitive resolution needs macOS; retain Package.resolved then. Source checkouts `work/utm-upstream`, `work/mlx-upstream`.
- Alpine3.25.0 digest `69447917796609cfd4bc55d0e4989e311549510ca3c5ee4eb768e25dce5f78bc`. Actual guest Linux7.3.8 and Firefox153.8.0esr. APK versions/image ID recorded, repositories are not immutable.
- Current `work/guest-data-v2`:rootfs3221225472 bytes; gzip338201459 bytes; GuestBoot, SHA256SUMS, packages/image ID. Raw rootfs SHA `2179e9923f21ac19cdc7c4e23dc67df44d5aedf250a1192515a185dd05f0caf4`; initramfs `4050a2c28e7084f2e3a27cf6283dad21f94e738a08563ae2962287aa34ed8457`; kernel `cdae11b1caaa204b398d735e159020e8a4d0387a43bf39315454b95d2b3ed0ca`. `work/guest-data` v1 must not be installed.
- `work/runtime-staged-v2`:current actual iOS frameworks+boot input; older `work/runtime-staged` has superseded boot input.
- Official Swift container digest `27e5cc21c07d96c69772d5ac5051c96fbb5c0ea4732ffcc598f173d8a29e4670`; core scratch `work/swift-build`. Docker27.2.0, local images `orbit-guest:local` and `orbit-guest-smoke:local`. Smoke QEMU11.1.4 is NOT the iOS binary.
- `work/guest-smoke-v2`:bounded logs/JSON/PNG. Avoid reading a previous run as current. `outputs/orbit-linux-browser-proof.png`:actual Linux browser proof, not iPhone UI.

## Commands and build/install gate

From `outputs/Orbit`: `python -m unittest discover -s Tests/Portable -v`; `python tools/check_source.py`; Windows guest build `.\tools\build_guest_windows.ps1 -OutputDirectory .\build\guest` (refuses overwrite). Linux core was actually run with `swift test --scratch-path /build --parallel` in official Swift container, read-only source and persistent scratch mount. Core unchanged since18-pass result; do not rerun without reason.

On macOS: install Xcode/Swift6.2+ and xcodegen; create venv with PyYAML6.0.3; `swift test --parallel`; `python tools/configure_project.py --profile open-model`; `xcodegen generate --spec project.generated.yml`; `xcodebuild -project Orbit.xcodeproj -scheme Orbit -resolvePackageDependencies -skipPackagePluginValidation`; `xcodebuild -project Orbit.xcodeproj -scheme Orbit -configuration Release -destination 'generic/platform=iOS' -derivedDataPath build/DerivedData -skipPackagePluginValidation CODE_SIGNING_ALLOWED=NO build`.

`Docs/BUILD.md` includes exact runtime staging, computer-profile CI inputs, model data download, Windows AltStore install. `xcrun` inventory actually failed ENOENT on Windows; Apple SDK unavailable. No Orbit IPA exists. User signs locally only after real unsigned artifact. Free signing refresh/nested frameworks/entitlements must be validated. No JIT/hypervisor/increased-memory/backgroundGPU entitlement assumed.

## Immediate continuation

1. DONE: collected final isolated input run, manually inspected before/focus/type/result images and saved successful real-browser evidence. Native event pacing updated to match conservative component settings; final grammar/MLX manifest parse passed again.
2. DONE: final format/link/contrast checks, evidence copies and source archive created. outputs/Orbit-prototype-source.zip excludes Runtime/disks/weights/build/cache and includes hidden workflows. Separate outputs/OrbitGuest contains current compressed disk/boot data. Canonical checkpoint stays local; repository handoff omits machine/thread identifiers.
3. DONE: explicit publication/free build approval received; public repository https://github.com/rtxt007/Orbit created, source uploaded and native/guest builds dispatched. Continue repairing actual compiler failures without asking publication permission again.
4. Execute native open-model build, fix actual compiler results; then guest workflow/computer profile, dynamic loading and signing/install. Keep compiled/executed/device evidence distinct.
5. On phone boot/view/manual takeover/tools, install exact local model, run genuine observe/action/check tasks. Measure memory/latency/heat/errors/interventions and compare small SmolVLM2, intermediate Qwen and4B only as resources permit. No benchmark ranking yet.
6. CPU probe without debugger, uncertain recovery, then separately background guest+model continuation. No auto-replay or force-close continuation claim.

Do not restart discovery, redesign approved UI, overwrite user data or publish without authorization. No approval is currently known to block independent local source/packaging work.

## Latest saved deliverables

- `outputs/OrbitGuest/`: current compressed v2 rootfs, GuestBoot, raw/compressed checksum files, exact package/image inventory and installation README. These are local Linux data artifacts, not an iOS app. Compressed rootfs338201459 bytes; do not copy compressed file to the app without decompressing.
- Final Windows portable result is `outputs/Orbit/Docs/PORTABLE-TESTS.json`; final grammar/manifest result in `Docs/SWIFT-SYNTAX.txt`; actual final structural/contrast/link check in `Docs/SOURCE-CHECKS.json`.
- Guest builders now reject any nonempty output folder, including partial builds. PowerShell syntax and actual refusal against existing v2 data were checked without modifying that data.
- Final input trace exited successfully. Actual screenshot visibly confirms copper kite and the saved-result text. Raw machine output and separate manual grading are preserved. No container/test session remains running. The immediate external gate is approval for public source placement and the macOS build; there is no pending local shell approval.

Final source archive: `outputs/Orbit-prototype-source.zip` with sibling SHA256. Summary: `outputs/DELIVERY.md`. Physical-device/model results remain absent. No build or remote publication has occurred.

## GitHub publication authorized — latest stage

The user authorized public source placement and free macOS build execution. Repository: https://github.com/rtxt007/Orbit (public, main), created and API-verified. This supersedes earlier pending-approval notes. No paid usage or signing secrets are authorized. Source upload/build verification are in progress; no build result exists yet.


Latest source repair: archive omission of App/Runtime and Apple Observation module/type collision fixed. Package/source ignore rules now distinguish root Runtime binaries from App/Runtime Swift source. New packaging regression passes. Core renamed ComputerObservation; all18 XCTest cases passed again locally, final app/MLX grammar and manifest parse passed. Windows portable suite12 total,11 pass/1symlink skip. Corrected source archive is being regenerated and uploaded in full; rerun foundation then full computer build against the corrected tree. Existing open-model run49116433362 may still report old missing-source/name-collision errors because it is pinned to the preceding commit. Guest run49116832283 is SUCCESS and its boot artifact is downloaded. Current local v2 raw disk kernel matches the CI kernel byte-for-byte; CI initramfs SHA25668a8638ea88521f0a9bf01a8ee6ebb9df8fb7f8fdb93f7e02033ad303983215b.
