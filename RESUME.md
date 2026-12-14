# Orbit continuation checkpoint

Current14December source update:0.1.1/build2 adds DesktopSize negotiation/full refresh and a user-triggered Lab computer report.21 shared tests and Swift grammar pass. The installed0.1.0 phone build reached Linux/xterm but its view is cropped; Firefox rendering/inference remain unverified. Updated Apple build is the next gate. See [resize notes](Docs/PHONE-RESIZE.md). Earlier build results below refer to0.1.0.

Updated 13 December 2026. This is the authoritative current state. Credit balance is unknown; saved progress enables resumption without promising uninterrupted execution.

## Immediate state

The foundation AND full computer iPhone builds PASSED. Both unsigned IPAs are downloaded, checksummed and inspected locally. The full app includes native MLX, its Metal library,49 interpreter-runtime frameworks, guest kernel/initramfs, the graphical computer adapters, live view and takeover source. Nothing has been installed or executed on the user's phone. No model weights have been downloaded and no inference has run. The combined local model/computer feasibility milestone remains UNPROVEN.

Next concrete external step: personal signing/install on the user's Windows computer and iPhone, using official AltServer/AltStore. Apple account interaction stays local to that software. Linux data transfer and an open-model download are also required before combined operation. Hugging Face API/data access is currently blocked by connection resets locally and HTTP429 in macOS CI; preserve this limitation, do not substitute a remote model or fabricate a benchmark.

## Product and authorization

The goal is a general-purpose LOCAL AI agent PLUS ITS OWN graphical computer with browser, files, terminal and potentially installed software. The agent observes, chooses actions, checks results and continues. Native open-weights inference is outside the Linux guest, inside the SAME iPhone hosting app. A webview-only assistant, shell-only computer or remote runtime is not the requested product. Jobs/newsletters were examples, not product scope limits.

User: iPhone17 Pro, reported iOS27.2.1; Windows computer only, no Mac. Personal developer installation first is acceptable. User explicitly authorized implementation, PUBLIC source publication at https://github.com/rtxt007/Orbit and free macOS builds. No need to ask publication/build approval again. No purchases, paid usage, public binary release or signing-secret transfer is authorized. Hosted macOS is for compilation only.

User accepted warm ivory/deep ink/burnt orange, serif headings and native controls and requested no visual changes. Preserve that direction. UICapsule search AND get_ui_details were actually used (Dynamic AI Composer); SwiftUI UI Patterns and relevant accessibility/color/typography skills were consulted. The saved design board is a labeled HTML fixture preview, not a native screenshot.

Initial actions require approval. Standing permissions are exact, scoped and expiring. Preferences/corrections and reviewed procedures are explicit; a few successes do not establish reliability. Home Screen continuation is a feasibility experiment. Current source pauses model/guest on background and offers a separate CPU continued-processing probe. Force-closing stops work.

## Saved source and delivery

- Source: `outputs/Orbit`; public repository https://github.com/rtxt007/Orbit . Source ZIP: `outputs/Orbit-prototype-source.zip`, sibling SHA256. Root Runtime binaries, weights, guest disks, caches and build products are excluded; App/Runtime source and hidden workflows MUST remain included.
- Full unsigned app: `outputs/Orbit-computer-unsigned.ipa`,99,846,335 bytes, SHA256 `d5077f3fa052a5b93e7ca6539e143bdd509f224813f4cad12ca90a3a10d4f48a`.
- Foundation unsigned app: `outputs/Orbit-foundation-unsigned.ipa`,596,546 bytes, SHA256 `3e1a7d2bde5a0b1f49718a4b2ecb69d5536ebb66b0c7caa9e08b5ab6e5bcff63`. Same bundle ID as computer build; installing another profile replaces the app.
- Local installation guidance: `outputs/START-HERE.md`; user summary: `outputs/DELIVERY.md`.
- Large Linux data: `outputs/OrbitGuest/rootfs.img.gz`,338,201,459 bytes; decompress to3GiB `rootfs.img`. Hashes, package/image inventory and GuestBoot are beside it. Baseline disk is `work/guest-data-v2/rootfs.img`; v1 is superseded. CI initramfs differs from the old local archive; kernel matches exactly.
- Accepted design board: `outputs/orbit-design-preview.png`; actual local Linux Firefox/input proof: `outputs/orbit-linux-browser-proof.png`. Neither is an iPhone screenshot. Detailed input before/click/type/result evidence is under repository `Docs/GuestSmoke`.
- Full downloaded build archives/logs: `work/ci/foundation-success.zip` and `work/ci/computer-success.zip`, extracted alongside. Full native compiler logs are there. Durable small public evidence: `Docs/CI/foundation-build.json`, `computer-build.json`, both IPA inspection JSONs, actual toolchains/core test logs, `computer-model-candidates.json`, `computer-runtime-provenance.json`, and successful transitive `Package.resolved`.

## Actual verification

| Layer | Result and limit |
|---|---|
| Foundation Apple build | SUCCESS, run49118447558, source1df0160b73188bce9aba20f9313a3a721e313879. Unsigned device IPA saved. |
| Full computer Apple build | SUCCESS, run49118450376, same source. Actual compile/link/packaging plus Mac runtime staging passed. Archive inspection confirms49 arm64/iOS frameworks, complete bundled dependency paths, QEMU, boot files, notices/provenance and MLX Metal library. No dynamic-loader or phone execution. |
| Shared Swift controller |18 XCTest cases COMPILED/EXECUTED successfully under Linux Swift6.2.4 and macOS/Xcode26.6/Apple Swift6.3.3. No iOS execution. |
| Portable checks |12 Windows tests:11pass/1symlink-privilege skip. Earlier Linux guest bridge7/7pass inclsymlink; guest CI passed its complete then-current suite. |
| Guest build CI | SUCCESS run49116832283; image/rootfs generation, bridge checks, kernel/initramfs artifact. Rootfs upload disabled. |
| Linux graphical computer | Actual v2 writable guest boot, DHCP, Xorg/Openbox/xterm, rendered Firefox, file/command roundtrip and RFB capture on Windows Docker/Linux QEMU. Controlled real click/type/button produced copper kite and Saved locally: copper kite. Manually graded screenshots/raw logs retained. Not UTM/iPhone/model-driven execution. |
| Open model | Native adapter and Metal library compiled/linked. NO weights, inference, fit/quality/speed/heat measurements. CI metadata script completed but all four API entries report HTTP429. |
| Phone/background | NO signing/install/guest boot/model/combined-loop/physical UI/background results. CPU probe authored only. |

Build URLs: https://github.com/rtxt007/Orbit/actions/runs/49118447558 and https://github.com/rtxt007/Orbit/actions/runs/49118450376 . Guest: https://github.com/rtxt007/Orbit/actions/runs/49116832283 . These runs succeeded; do not launch duplicates merely to collect status.

## Implementation and known limits

Typed JSON tools and actor observe/action/check controller implement30step budget, approval for initial reads/writes, stale-observation guards, write-ahead checkpoints, cancellation/takeover invalidation and uncertain-effect recovery without replay. UI, real native file diagnostic, optional Apple text baseline, reviewed memory/procedures, native local MLX loading/checksums, screenshot-conditioned bounded ChatSession, metrics, actual QEMU dlopen/thread entry points, loopback RFB/QMP and virtio command/file bridge are authored. Apple proprietary text baseline does not replace open weights.

QEMU is launched once per app process, no subprocess, remote runtime, JIT or hypervisor. Fatal QEMU/memory pressure can terminate the app. No guest RAM snapshots, desktop procedure replay, installed-software management UI or validated arbitrary-task reliability. Native-file procedures are currently the supported replay path. Exact screenshot revision checks may pause animated screens. Phone performance and memory contention remain unknown. Conservative RFB pacing matches the successful Linux component check (one-second pointer dwell,150ms key events,three-second settling) but is unmeasured on phone.

Real bugs corrected: symlink-parent escape, stale serial replies, guest container-marker/read-only-root setup, Firefox title lookup/input pacing, CI optional gzip/root-owned boot export, overly broad Runtime archive exclusion, Apple Observation/core type name collision, third-party tokenizer macro trust boundary. The replacement tokenizer bridge retains upstream MIT attribution. App/Runtime six source files are in the successful build. Historical failed-build logs remain in work/ci and GitHub.

## Dependency pins and downloaded inputs

- UTM SE v5.0.9-2; source `3d4b8d8cb1ce93a8b1a9610695c12487685f0c15`; official `work/UTM-SE.ipa`237,418,770 bytes; SHA256 `cb640d26b6edf710ef2469c05d88b3a19225ff3a3169fa7a966bd2031fe10330`. Retained runtime49frameworks; Mac staging and actual final IPA inspected. Third-party GPL/LGPL/other terms remain distinct from Orbit MIT. Complete corresponding-source/notice inventory is required before broader binary distribution.
- MLX LM `191bdfa76336a5103bc5e8d8687f03ba57cc4532`; MLX0.33.1; Tokenizers `bd29696aa427a913812c7ef5cb03874633b04bfa`. Exact successful transitive revisions in `Docs/CI/Package.resolved`.
- Alpine3.25.0 image digest `69447917796609cfd4bc55d0e4989e311549510ca3c5ee4eb768e25dce5f78bc`; exact installed inventory accompanies guest data. Linux7.3.8, Firefox153.8.0esr. Local smoke QEMU11.1.4 is not the iOS runtime.
- Kernel SHA256 `cdae11b1caaa204b398d735e159020e8a4d0387a43bf39315454b95d2b3ed0ca`; CI initramfs `68a8638ea88521f0a9bf01a8ee6ebb9df8fb7f8fdb93f7e02033ad303983215b`; local initramfs `4050a2c28e7084f2e3a27cf6283dad21f94e738a08563ae2962287aa34ed8457`; local raw rootfs `2179e9923f21ac19cdc7c4e23dc67df44d5aedf250a1192515a185dd05f0caf4`.
- Correct smallest model conversion: `mlx-community/SmolVLM2-500M-Video-Instruct-mlx`, web-confirmed pin `fa57db46815177fbdfd65cc85a2b3416a8332268`, card Apache-2.0, about1.02GB. Weight SHA256 displayed upstream `a9839c8f79ecc93e54a00dc73cc0e68ba477debcd065d50c1c289fbb1075f981`. Earlier HuggingFaceTB conversion namespace came from an outdated README example and is corrected. Full pinned API inventory and local data still unavailable. See Benchmarks/models.json and Docs/MODELS.md for four-candidate comparison protocol, not fabricated scores.

## Reproduce checks/build/install

From source root: `python -m unittest discover -s Tests/Portable -v`; `swift test --parallel`; `python tools/check_source.py`; `python tools/package_source.py --output ../Orbit-prototype-source.zip`. Windows can use the existing approved Swift6.2 Docker test/syntax commands; scratch folder `work/swift-build`. Do not rerun passing checks without a new relevant change.

Build commands and inputs are in Docs/BUILD.md. On macOS: `python3 tools/configure_project.py --profile computer`, `xcodegen generate --spec project.generated.yml`, reuse Docs/CI/Package.resolved in the generated workspace, resolve packages, then xcodebuild Release for generic/platform=iOS with CODE_SIGNING_ALLOWED=NO. Stage verified runtime/GuestBoot first with tools/stage_runtime.py. Final artifacts are unsigned. Inspect with `python tools/inspect_orbit_ipa.py --ipa PATH --profile computer --report REPORT.json`.

For fresh CI: guest artifacts expire after one day. Run Guest image build with upload_disk=false; then manually dispatch Native iPhone feasibility build profile=computer with NEW guest run ID and verified UTM checksum. Existing branch fallback49116832283 is this snapshot, not a permanent input. Main commits do not build automatically; dedicated build/foundation or build/computer pushes do. Current build branches remain at successful source1df0160b73188bce9aba20f9313a3a721e313879. Update refs with a lease, never overwrite unknown changes.

GitHub Free storage/billing was read, no settings changed. Latest artifact total109,025,147 bytes across6artifacts, within observed0.5GB allowance. Native artifact caps foundation40MB/full400MB, retention1day. Large rootfs upload remains off. Public standard macOS runner compute is free; no paid spending is authorized. Signed download URLs are temporary secrets: never print, log or commit them.

Windows installation: official AltServer/AltStore and Microsoft Store iTunes guide; current guide says iCloud not required. Typical desktop paths were absent; Store package inventory access was denied, so installation state is unknown. User must connect/unlock/trust phone, enable Developer Mode and authenticate locally. Signing nested frameworks and actual installation remain untested. Full guest rootfs belongs in app Documents/Orbit/Computer/rootfs.img; verified model contents incl orbit-model.json go in Documents/Orbit/Models/current. No Apple credentials in source/CI/chat.

## Ordered remaining work

1. DONE: current documentation/evidence published to main and111-file source ZIP/checksum regenerated. App source in delivered IPA is the successful revision above; later documentation/inspection-helper changes do not alter it. Next action is step2, personal installation; no build or task approval is waiting.
2. Personal sign/install on physical iPhone; retain exact install/provisioning errors. Start with file diagnostic and denial/recovery checks, then actual embedded guest boot/live view/manual input/commands/files. No claim that compile proves dynamic loading.
3. On a reachable Hugging Face connection, run the pinned downloader from Docs/BUILD.md, verify complete manifest and transfer model. Compare500M/2B/3B/4B candidates with the same observations/goals. No model or benchmark has run yet.
4. Run the generic model+desktop observe/action/check loop; independently inspect actual form/file outcomes, takeover, interventions, checkpoints and uncertain effects. Record exact device/OS/debugger status, cold/warm latency, MLX/process memory, heat/errors and reliability limits.
5. Probe Home Screen CPU continuation, expiry/suspension/termination/relaunch; then separately investigate guest+model continuation and GPU eligibility. Current app pauses them. Never promise force-close continuation.

The full local canonical checkpoint retains workspace/thread ownership and intermediate paths. This portable copy intentionally omits machine/thread identifiers.
