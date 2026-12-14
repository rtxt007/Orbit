# Orbit

A native iPhone feasibility prototype for a local general-purpose agent and its own graphical Linux computer.

**Feasibility foundation:**21 shared Swift tests pass. The Linux desktop, Firefox, file/command tools and a real click/type/result check have run locally on Windows Docker. The foundation and full MLX/computer profiles now compile and produce unsigned iPhone IPAs. First phone launch, native file/approval execution and initial Linux boot are established. Full browser rendering, inference and background capability remain unverified. This is not the completed iPhone computer-use milestone.

Read the durable [resume checkpoint](RESUME.md) first when continuing this work. The accepted [design preview](Design/preview.html) contains UI fixtures, not a running app.

Orbit pairs a native agent/controller with an in-process Linux computer. Native MLX inference runs outside the guest, on the same phone. The computer is intended to include its own desktop, Firefox, files, terminal and software, with a live view and takeover. The first controlled tasks evaluate these general abilities; they do not narrow the app to form filling or job applications.

Implemented source includes typed observation/action/check boundaries, approval for initial actions, exact expiring standing grants, write-ahead checkpoints, interruption recovery, manual takeover input, reviewed memory/procedures, real native file diagnostics, optional Apple text baseline, native local-weight MLX inference, embedded QEMU loading, local RFB/QMP/guest tools, and a separate Home Screen CPU probe. Missing/unfinished capabilities stay visible in the interface.

The accepted visual direction uses warm ivory, deep ink, burnt-orange actions, system serif headings and clear native controls. The HTML design artifact is not an embedded browser runtime or a native screenshot.

- [Build profiles, macOS workflow and Windows installation](Docs/BUILD.md)
- [Architecture and exact boundaries](Docs/ARCHITECTURE.md)
- [Model comparison and measurement protocol](Docs/MODELS.md)
- [Actual verification and remaining blockers](Docs/VERIFICATION.md)
- [Dependency provenance and design references](Docs/SOURCES.md)
- [Verified UTM artifact inspection](Docs/RUNTIME-ARTIFACT.json)
- [Durable progress checkpoint](RESUME.md)

From this directory, portable checks run with `python -m unittest discover -s Tests/Portable -v`; native core checks require `swift test`. Native builds completed successfully in the public repository. Both unsigned IPAs are saved locally with checksums and archive inspection. No Apple credentials are in the project.

The current app intentionally pauses the agent and guest CPU when backgrounded. The separate CPU probe measures continued processing; guest/model background continuation is not yet demonstrated. No paid service, remote runtime, JIT, hypervisor, increased-memory or background-GPU entitlement is assumed.

Public source repository: [rtxt007/Orbit](https://github.com/rtxt007/Orbit). The owner authorized publication and free macOS build execution. The [full computer build](https://github.com/rtxt007/Orbit/actions/runs/49118450376) succeeded; [build and archive evidence](Docs/CI/computer-build.json) records its exact source revision. Next is local signing/install and actual phone execution.

Current source is0.1.1/build2: [boot-display resize correction and local computer report](Docs/PHONE-RESIZE.md). The previous0.1.0 IPA compiled/installed; this updated native build is being validated separately.
