# Build and install Orbit

Current14December source update:0.1.1/build2 adds DesktopSize negotiation/full refresh and a user-triggered Lab computer report.21 shared tests and Swift grammar pass. The installed0.1.0 phone build reached Linux/xterm but its view is cropped; Firefox rendering/inference remain unverified. Updated Apple build is the next gate. See [resize notes](PHONE-RESIZE.md). Earlier build results below refer to0.1.0.

These commands are prepared and reviewable. **Both foundation and full computer profiles successfully compiled and packaged unsigned iPhone apps on hosted macOS. Installation and execution remain untested.** `Docs/VERIFICATION.md` distinguishes executed checks from planned checks. The [durable handoff](../RESUME.md) preserves the complete task state.

## Build profiles

| Profile | Contents | Required external artifacts |
|---|---|---|
| `foundation` | SwiftUI app, real native file diagnostic, controller, memory, procedures, optional Apple text model, background CPU probe | macOS/Xcode only |
| `open-model` | Foundation profile plus native MLX VLM package and real local-weight loader | macOS/Xcode with Swift 6.2+, then a checksum-manifest model folder on the phone |
| `computer` | Open-model profile plus embedded interpreter-only QEMU, framebuffer/input and guest tools | Verified UTM SE IPA, built guest kernel/initramfs, persistent rootfs data on phone |

The Apple baseline is not the open-model implementation. The file diagnostic is not the Linux computer. The `computer` profile is the source path to the intended local architecture; successful compilation still does not establish successful guest/model operation.

## Current result and next external action

The owner authorized source publication and free build execution. Source is published at [rtxt007/Orbit](https://github.com/rtxt007/Orbit), and [native builds](https://github.com/rtxt007/Orbit/actions/workflows/ios-build.yml) completed successfully. The guest build passed after fixing CI export permissions. A public repository uses free standard hosted runners; private repositories consume included allowance and can incur charges after it is exhausted. No paid use is authorized. The native upload is bounded to400MB with one-day retention; recheck remaining artifact allowance before additional runs. See [GitHub's runner documentation](https://docs.github.com/en/actions/reference/runners/github-hosted-runners).

The workflow files must be at the selected repository root under `.github/workflows`; upload the **contents of `outputs/Orbit`**, not its enclosing directory. A copy of the durable checkpoint is included there as repository `RESUME.md`.

The [foundation build](https://github.com/rtxt007/Orbit/actions/runs/49118447558) and [full computer build](https://github.com/rtxt007/Orbit/actions/runs/49118450376) both passed on source `1df0160b73188bce9aba20f9313a3a721e313879`. The full unsigned IPA is saved in the local delivery as `outputs/Orbit-computer-unsigned.ipa` (99,846,335 bytes; SHA256 `d5077f3fa052a5b93e7ca6539e143bdd509f224813f4cad12ca90a3a10d4f48a`). [Archive inspection](CI/computer-ipa.json) passed for all49 arm64/iOS frameworks, guest boot data, provenance and bundled dependency paths. The MLX Metal library is present. This is build evidence, not dynamic-loader/guest/inference execution.

Next, sign/install the IPA using local Windows AltServer/AltStore, transfer the uncompressed guest data and a verified model folder, and run the phone sequence below. For a fresh build after the one-day guest artifact expires, rerun **Guest image build** with `upload_disk=false`, then manually run **Native iPhone feasibility build** with `profile=computer`, its new guest run ID and the pinned UTM checksum. Main source commits do not trigger builds; only explicit `build/foundation` / `build/computer` branch pushes do so. The current branch fallback guest run is a dated snapshot and must be refreshed after expiry.

The workflow uses `macos-26` standard runners and records the selected Xcode/Swift versions. MLX source requires Swift 6.2+. Toolchain availability is checked by the build, not assumed to be proven here. Top-level source pins are fixed. The successful build's complete transitive lockfile is saved as `Docs/CI/Package.resolved`, with actual toolchain/runtime evidence beside it. To reuse that resolution after XcodeGen, copy it into `Orbit.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` before dependency resolution. Retain that lockfile and the installed Alpine inventory when reproducing.

Artifacts expire after one day. Public standard runner compute is free; artifact storage has its own allowance. Keep paid Actions spending disabled and check available storage before dispatch. Billing/storage were read for the free-usage preflight; no billing setting was changed, and no paid consumption is authorized.

## Local macOS commands

From the source root, with Xcode installed and selected:

```sh
brew install xcodegen
python3 -m venv build/venv
build/venv/bin/pip install PyYAML==6.0.3
swift test --parallel
build/venv/bin/python tools/configure_project.py --profile open-model
xcodegen generate --spec project.generated.yml
xcodebuild -project Orbit.xcodeproj -scheme Orbit -resolvePackageDependencies -skipPackagePluginValidation
xcodebuild -project Orbit.xcodeproj -scheme Orbit -configuration Release -destination 'generic/platform=iOS' -derivedDataPath build/DerivedData -skipPackagePluginValidation CODE_SIGNING_ALLOWED=NO build
```

The app is `build/DerivedData/Build/Products/Release-iphoneos/Orbit.app`. The workflow packages it as `Payload/Orbit.app` in `Orbit-unsigned.ipa`. An unsigned build artifact cannot launch on a stock phone until signed/provisioned.

## Embedded runtime input, now byte-verified

- [Official UTM SE v5.0.9-2 artifact](https://github.com/utmapp/UTM/releases/download/v5.0.9-2/UTM-SE.ipa)
- Published and locally verified SHA256: `cb640d26b6edf710ef2469c05d88b3a19225ff3a3169fa7a966bd2031fe10330`
- Source revision: `3d4b8d8cb1ce93a8b1a9610695c12487685f0c15`
- Actual local download: workspace `work/UTM-SE.ipa`, 237,418,770 bytes, excluded from source ZIP.
- [Machine-readable inspection](RUNTIME-ARTIFACT.json): all 56 frameworks are arm64/iOS-device; embedding symbols are present; complete artifact has no missing `@rpath` file paths. This is a byte/metadata inspection, not a dynamic-loader test.

The runtime stager prunes other guest CPU QEMU frameworks, retains the non-QEMU dependency frameworks and qemu data, and embeds guest boot data. It rejects a non-SE app, checksum mismatch, unsafe archive paths, symlinks and incomplete input. No downloaded native code is loaded from Documents at runtime. No JIT, hypervisor, increased-memory or background-GPU entitlement is requested.

```sh
python3 tools/stage_runtime.py --ipa /path/to/UTM-SE.ipa --sha256 cb640d26b6edf710ef2469c05d88b3a19225ff3a3169fa7a966bd2031fe10330 --guest-boot build/guest/GuestBoot --output Runtime
bash tools/check_runtime_macos.sh Runtime
python3 tools/configure_project.py --profile computer
xcodegen generate --spec project.generated.yml
# Run the xcodebuild commands above.
```

`OrbitQEMUBridge.m` resolves the three pinned UTM entry points and starts QEMU in a thread once per app process. It does not launch a subprocess or a server. QEMU exposes only localhost RFB `5907`, QMP `5908` and virtio guest-agent transport `5909`; guest networking is user-mode NAT without forwarded inbound ports. `EmbeddedComputerHost.swift` contains the exact machine arguments. Restarting QEMU requires relaunching the app. Fatal QEMU failures or memory pressure can terminate the app; the controller records uncertain actions for inspection.

If the release artifact cannot load, retain the linker/runtime error and compare against the [pinned UTM iOS development process](https://github.com/utmapp/UTM/blob/3d4b8d8cb1ce93a8b1a9610695c12487685f0c15/Documentation/iOSDevelopment.md). A full UTM fork or compatible staged Sysroot may be needed. Do not claim that symbol presence proves dynamic loading. The current path deliberately avoids the iOS helper extension used by UTM for `qemu-img` by importing a prebuilt raw rootfs; snapshots/disk conversion are not implemented.

## Linux guest data build

On Linux with a working Docker engine and e2fsprogs:

```sh
sudo bash Guest/build-image.sh build/guest
```

This builds x86_64 Alpine 3.25.0 with the Linux `virt` kernel, Xorg/Openbox, Firefox ESR, terminal and Python bridge. The recipe records exact installed APK versions and the container image ID. It makes a 3 GiB **sparse raw ext4 data image** without a partition table, booted directly with `root=/dev/vda`. Host iOS architecture remains arm64; the guest CPU is emulated x86_64. Interpreter performance is unknown.

On Windows with Docker Desktop running, the same data can be built without a user-installed Linux distribution:

```powershell
.\tools\build_guest_windows.ps1 -OutputDirectory .\build\guest
```

That Windows path has now executed successfully. The current validated local data is in workspace `work/guest-data-v2`; version 1 was superseded after real boot testing exposed container markers/read-only root setup. The current image removes Docker's marker, writes a guest fstab and enables root/fsck/localmount plus eudev. A separate Linux QEMU smoke harness boots a disposable overlay, so tests do not modify the baseline disk. This is local component validation, not iOS/UTM SE execution.

Copy `rootfs.img` into the app's Documents path `Orbit/Computer/rootfs.img` using Files or Windows file sharing. Kernel/initramfs are embedded by the computer profile. Allow a long first boot; inspect `Orbit/Computer/boot.log`, `/var/log/orbit-xorg.log` and `/var/log/orbit-agent.log` if the desktop/bridge does not start. The native readiness probe verifies RFB plus a guest bridge ping; it does not establish that Firefox rendered correctly. Inspect the real screen before agent evaluations.

### Reproduce the local component smoke test

From the source root with Docker Desktop's Linux engine running, build the separate developer harness:

```sh
docker build --platform linux/amd64 --tag orbit-guest:local Guest
docker build --file Guest/Dockerfile.smoke --tag orbit-guest-smoke:local Guest
docker run --rm --memory=3g --mount type=bind,source=ABSOLUTE_GUEST_DATA_FOLDER,target=/input,readonly --mount type=bind,source=ABSOLUTE_EVIDENCE_FOLDER,target=/evidence orbit-guest-smoke:local
```

Use absolute host folders for the two placeholders. The input folder contains `rootfs.img` and `GuestBoot`. The writable evidence folder must already exist. The harness makes a disposable qcow2 overlay, boots Linux QEMU, exercises the guest command/file bridge, checks the Firefox window, captures the RFB framebuffer and sends controlled fixture input only after its field has rendered. Inspect the resulting before/after PNG and JSON; dispatched input alone is not success. This process is bounded and terminates its own QEMU. It neither runs the iOS artifact nor benchmarks the phone.

The local source archive is reproducible with `python tools/package_source.py --output ../Orbit-prototype-source.zip`. It excludes runtime libraries, disk images, model weights, build products and caches while retaining hidden CI workflows. The separate `OrbitGuest` output contains compressed guest data and hashes; decompress before device file transfer.

## Local model data

Start with a small model from the [comparison matrix](MODELS.md). It must be an MLX-compatible safetensors/tokenizer conversion, not arbitrary PyTorch weights. Review the model card/license and obtain a full immutable 40-character revision from its repository before running:

```sh
python3 tools/download_model.py --repository mlx-community/SmolVLM2-500M-Video-Instruct-mlx --revision fa57db46815177fbdfd65cc85a2b3416a8332268 --accept-license apache-2.0 --output build/Models/SmolVLM2
```

The SmolVLM conversion namespace was corrected against its actual repository. Its [commit](https://huggingface.co/mlx-community/SmolVLM2-500M-Video-Instruct-mlx/commit/fa57db46815177fbdfd65cc85a2b3416a8332268) and Apache-2.0 card declaration were verified through the web. The model is about1.02GB. The pinned API inventory/download still fails locally with connection resets; the macOS candidate API probe received HTTP429 for all four entries. Raw CI errors are in `CI/computer-model-candidates.json`. This command remains blocked on network access to Hugging Face; no weights have been downloaded. The downloader refuses a moving `main` revision, a mismatched/missing declared license, an existing destination, or a byte-budget/checksum mismatch. It downloads public data only and never reads a token. A failure leaves an incomplete folder for inspection rather than treating partial weights as installed.

Copy the completed folder's **contents**, including `orbit-model.json`, into the app's `Orbit/Models/current/`. Files should include `config.json`, tokenizer files and all safetensors shards. The app checks every file against its manifest before loading through `VLMModelFactory`, outside the guest. It does not fetch weights or call a model service. Select **Open model · native MLX** and **Local Linux computer** only after boot. Native-file goals can also test the open model without the VM; some VLM processors require an image and may reject text-only input.

## Windows signing/install

Follow the [current official AltStore Windows guide](https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows) at install time. It currently calls for Microsoft's iTunes, AltServer for Windows, trusting the phone, Wi-Fi sync, and Developer Mode. The guide now says iCloud is not required; older instructions differ. The user signs into Apple locally in the official tool, never in this source, chat, CI logs or repository secrets.

Import the unsigned IPA into AltStore for re-signing. Check actual nested-framework signing, background-task identifiers and provisioning on this device. Free signing normally needs refreshing after seven days; an IPA with more runtime frameworks is not proof of successful signing. CPU continued-processing support, background GPU eligibility, model memory limits and runtime stability each need separate device evidence. No paid entitlement, paid account or JIT setup is required by the prepared base experiment, and no guarantee of install eligibility is made before testing.

## First phone acceptance sequence

1. Launch the foundation/open-model build; run the **File check · no AI**, approve save and reopen separately, inspect the real file, export the checkpoint. Decline one proposed action and confirm no effect.
2. Try an open-model native-file goal, inspect its actual output and errors. No successful model execution has yet been recorded.
3. Install the computer build and copy rootfs; boot, inspect the actual desktop and Firefox, test a manual click/type/scroll and a local command/file round trip. Validate takeover while model generation is in progress.
4. Run the controlled form/file evaluation goals with the model and guest together. Observe, approve, execute, and inspect the changed computer. Record error/intervention rates, actual memory/latency, thermal state and resource contention.
5. Pause/resume, interrupt an action, relaunch, inspect uncertain effects before acknowledging recovery. No action is retried automatically.
6. Start the separate 120-batch CPU background probe, go Home, return, export its log. Repeat without a debugger. Guest/model background operation remains a subsequent experiment; this build intentionally pauses them when backgrounded. Force-closing stops continued work.
