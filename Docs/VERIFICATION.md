# Verification record - 13 December 2026

Current14December source update:0.1.1/build2 adds DesktopSize negotiation/full refresh and a user-triggered Lab computer report.21 shared tests and Swift grammar pass. The installed0.1.0 phone build reached Linux/xterm but its view is cropped; Firefox rendering/inference remain unverified. Updated Apple build is the next gate. See [resize notes](PHONE-RESIZE.md). Earlier build results below refer to0.1.0.

## Compiled and packaged for iPhone

Both [foundation run49118447558](https://github.com/rtxt007/Orbit/actions/runs/49118447558) and [computer run49118450376](https://github.com/rtxt007/Orbit/actions/runs/49118450376) succeeded on source `1df0160b73188bce9aba20f9313a3a721e313879`, using actual Xcode26.6, Apple Swift6.3.3 and macOS26.7.3. They compiled/linked and packaged unsigned device IPAs. The full computer profile includes MLX and embedded UTM SE interpreter frameworks plus guest kernel/initramfs. No signing credentials were used.

Actual downloaded IPA checksums/metadata are in [foundation inspection](CI/foundation-ipa.json) and [computer inspection](CI/computer-ipa.json). The full app is99,846,335 bytes, SHA256 `d5077f3fa052a5b93e7ca6539e143bdd509f224813f4cad12ca90a3a10d4f48a`. All49 runtime frameworks are arm64/iOS-device; bundled dependency paths, QEMU, boot data, notices/provenance and MLX default.metallib are present. The helper reads actual archive bytes; it does not run the app or validate personal provisioning.

Small durable evidence is in Docs/CI: actual toolchains/core test output, successful transitive Package.resolved, build status/source revision JSON, runtime provenance and raw model metadata failures. Full native compiler logs and original downloaded evidence ZIPs are retained in local work/ci. The local delivery includes both unsigned IPAs and checksums. Public source excludes native binaries, models, disks, secrets and build caches.

## Executed component checks

- 18 shared Swift XCTest cases passed after actual compilation under Linux Swift6.2.4 and hosted macOS Apple Swift6.3.3. Coverage includes approval/denial, stale observations, takeover/cancellation, write-ahead failure, uncertain recovery, budgets, exact/expiring grants, tool JSON, procedures, path boundaries, RFB/framebuffer and stale serial correlation. This does not prove execution inside the iOS app.
- 12 Windows portable tests:11pass/1symlink-privilege skip. A separate Linux guest bridge suite passed7/7 including symlink; successful guest CI ran its complete then-current suite and generated rootfs/kernel/initramfs. The later archive regression checks that App/Runtime and hidden workflows are retained.
- [Guest CI run49116832283](https://github.com/rtxt007/Orbit/actions/runs/49116832283) succeeded. Rootfs upload was disabled; boot data was downloaded and used by the successful computer build. CI kernel matches the locally tested kernel; rebuilt CI initramfs hash is recorded separately.
- Real v2 Linux data built and booted under local Linux QEMU on Windows Docker, with writable root, DHCP, Xorg/Openbox/xterm, rendered Firefox, command execution, exact file roundtrip and RFB framebuffer. This is not the iOS UTM interpreter.
- Controlled real click/type/button input visibly produced copper kite and Saved locally: copper kite in Firefox. Before/click/type/result screenshots, raw machine logs and separate manual grading are in [GuestSmoke](GuestSmoke). Fast events initially failed; conservative pointer/key/settling delays passed and are mirrored in native source. This was manually graded, not AI task completion or phone performance.
- Official interpreter-only UTM SE archive was downloaded/checksummed against the release, inspected and staged locally; actual Mac staging also passed in the full build. Device architecture/dependency paths were inspected again in the final Orbit IPA. No dynamic load/boot execution yet.
- Swift grammar/package manifest, portable format/local links and declared token contrast were checked. Design board was rendered and visually inspected. That board is HTML fixture output, not a native screenshot. UICapsule search/details were used; user accepted the direction.

## Errors corrected

Real tests exposed a symlink-parent escape, queued serial response carry-over, guest container-marker/read-only-root boot setup, modern Firefox title lookup and input pacing. CI exposed optional gzip redirection, root-only initramfs export, a Runtime-folder source omission and an Apple Observation/core type name collision. All six App/Runtime source files are now packaged and core type is ComputerObservation. Tokenizer integration now uses an explicit local adapter with upstream MIT attribution, resolving the dependency macro trust blocker without a blanket macro-validation bypass.

## Not executed or proven

- No personal signing, installation, launch, native screenshot, VoiceOver, Dynamic Type, dark appearance or Reduced Motion device results.
- No iOS QEMU dynamic loading, guest boot, real phone framebuffer/input, takeover or guest file/command roundtrip.
- No model weights downloaded or local inference. CI's metadata step completed but **all four entries contain HTTP429 errors**; this is not resolved model metadata. Local API requests reset with WinError10054. The smallest conversion namespace was corrected to mlx-community and its real commit/card license verified through web pages; full pinned API inventory/download remains blocked. See [models](MODELS.md).
- No combined model/computer agent task, model quality/speed/memory/heat or reliability benchmark. No generalized desktop procedure replay or guest RAM snapshots. Procedures currently support native-file replay.
- No physical Home Screen background, expiry, suspension, termination or relaunch result. Current source intentionally pauses agent/guest on background and provides a separate CPU continued-processing probe. Force-close stops work.

The full local model/computer feasibility milestone remains **unproven** despite successful iPhone compilation and substantial component execution. Next: sign/install locally, transfer data, verify actual guest/model operation and perform the ordered tests in [BUILD.md](BUILD.md). Publication and free-build authorization are already granted.
