# Build and install Orbit

These commands are prepared and reviewable. **Native build attempts have started on hosted macOS; a successful app build and install are not yet recorded.** `Docs/VERIFICATION.md` distinguishes executed checks from planned checks. The [durable handoff](../RESUME.md) preserves the complete task state.

## Build profiles

| Profile | Contents | Required external artifacts |
|---|---|---|
| `foundation` | SwiftUI app, real native file diagnostic, controller, memory, procedures, optional Apple text model, background CPU probe | macOS/Xcode only |
| `open-model` | Foundation profile plus native MLX VLM package and real local-weight loader | macOS/Xcode with Swift 6.2+, then a checksum-manifest model folder on the phone |
| `computer` | Open-model profile plus embedded interpreter-only QEMU, framebuffer/input and guest tools | Verified UTM SE IPA, built guest kernel/initramfs, persistent rootfs data on phone |

The Apple baseline is not the open-model implementation. The file diagnostic is not the Linux computer. The `computer` profile is the source path to the intended local architecture; successful compilation still does not establish successful guest/model operation.

## Immediate next external action

The owner authorized source publication and free build execution. Source is published at [rtxt007/Orbit](https://github.com/rtxt007/Orbit), and [native build attempts](https://github.com/rtxt007/Orbit/actions/workflows/ios-build.yml) are running. The guest build passed after fixing CI export permissions. A public repository uses free standard hosted runners; private repositories consume included allowance and can incur charges after it is exhausted. No paid use is authorized. The native upload is bounded to400MB with one-day retention; recheck remaining artifact allowance before additional runs. See [GitHub's runner documentation](https://docs.github.com/en/actions/reference/runners/github-hosted-runners).

The workflow files must be at the selected repository root under `.github/workflows`; upload the **contents of `outputs/Orbit`**, not its enclosing directory. A copy of the durable checkpoint is included there as repository `RESUME.md`.

1. Run **Native iPhone feasibility build** with `profile=open-model` first. It runs the authored shared Swift tests, resolves packages, compiles an unsigned iPhone app and uploads build logs, toolchain versions and an IPA. Repair any actual compiler errors before calling the native foundation built.
2. Run **Guest image build**. It uploads `orbit-guest-boot`. The large `orbit-guest-rootfs` upload is off by default; enable it only after checking available free artifact storage, or use the already built local disk. This is a data build, not a persistent hosted runtime. Record the run ID; when using the disk upload, download/extract `rootfs.img.gz` on Windows.
3. Run **Native iPhone feasibility build** again with `profile=computer`, the completed guest run ID, and the pinned UTM checksum below. No Apple signing credentials are used by CI.
4. Download the resulting unsigned IPA. Install/re-sign using the user's local Windows AltServer/AltStore flow. Then copy the guest/model data and run the phone acceptance sequence.

The workflow uses `macos-26` standard runners and records the selected Xcode/Swift versions. MLX source requires Swift 6.2+. Toolchain availability is checked by the build, not assumed to be proven here. Top-level source pins are fixed; transitive `Package.resolved`, installed XcodeGen and Alpine APK versions become build evidence on the first successful run. Retain those lockfiles/artifacts for subsequent reproduction.

Artifacts expire after one day. Public standard runner compute is free; artifact storage has its own allowance. Keep paid Actions spending disabled and check available storage before dispatch. No billing setting has been read or changed by this prototype, and no paid consumption is authorized.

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
python3 tools/download_model.py --repository HuggingFaceTB/SmolVLM2-500M-Video-Instruct-mlx --revision FULL_40_CHARACTER_REVISION --accept-license apache-2.0 --output build/Models/SmolVLM2
```

The revision placeholder is intentionally not a fabricated pin. The local Hugging Face API metadata probe failed with connection resets; see `Benchmarks/models.json`. The downloader refuses a moving `main` revision, a mismatched/missing declared license, an existing destination, or a byte-budget/checksum mismatch. It downloads public data only and never reads a token. A failure leaves an incomplete folder for inspection rather than treating partial weights as installed.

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
