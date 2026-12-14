import Foundation
import Observation
import OrbitCore

@MainActor @Observable
final class EmbeddedComputerHost {
    static let shared = EmbeddedComputerHost()
    private(set) var status = "Not installed yet"
    private(set) var started = false
    private(set) var ready = false
    private(set) var frame: Data?
    private(set) var computer: LocalDesktopComputer?
    private var preparation: Task<Void, Never>?
    private var nonce = UUID().uuidString
    var isBundled: Bool { FileManager.default.fileExists(atPath: library.path) }
    private var library: URL {
        Bundle.main.bundleURL.appendingPathComponent("Frameworks/qemu-x86_64-softmmu.framework/qemu-x86_64-softmmu")
    }
    private var bootDirectory: URL { Bundle.main.bundleURL.appendingPathComponent("GuestBoot", isDirectory: true) }
    private var workspace: URL { URL.documentsDirectory.appendingPathComponent("Orbit/Computer", isDirectory: true) }

    func boot() {
        guard !started, preparation == nil else { return }
        guard isBundled else { status = "This build has no embedded QEMU runtime."; return }
        preparation = Task {
            defer { preparation = nil }
            do {
                let root = workspace.appendingPathComponent("rootfs.img")
                guard FileManager.default.fileExists(atPath: root.path) else { throw AgentError.unavailable("Copy the built rootfs.img into Orbit/Computer using Files before booting.") }
                let kernel = bootDirectory.appendingPathComponent("vmlinuz-virt"), initrd = bootDirectory.appendingPathComponent("initramfs-virt")
                guard FileManager.default.fileExists(atPath: kernel.path), FileManager.default.fileExists(atPath: initrd.path) else { throw AgentError.unavailable("The guest kernel/initramfs are missing from the embedded-computer build.") }
                let firmware = Bundle.main.bundleURL.appendingPathComponent("qemu", isDirectory: true)
                let argv = ["qemu-system-x86_64", "-L", firmware.path, "-machine", "q35", "-accel", "tcg,thread=single", "-cpu", "qemu64", "-smp", "1", "-m", "1024",
                            "-kernel", kernel.path, "-initrd", initrd.path, "-append", "root=/dev/vda rw console=ttyS0 modules=virtio_pci,virtio_blk,ext4 orbit_nonce=\(nonce)",
                            "-drive", "file=\(root.path),if=virtio,format=raw,cache=writeback", "-device", "virtio-vga", "-device", "usb-ehci", "-device", "usb-tablet",
                            "-netdev", "user,id=net0", "-device", "virtio-net-pci,netdev=net0", "-display", "none", "-vnc", "127.0.0.1:7",
                            "-qmp", "tcp:127.0.0.1:5908,server=on,wait=off", "-chardev", "socket,id=agent,host=127.0.0.1,port=5909,server=on,wait=off",
                            "-device", "virtio-serial-pci", "-device", "virtserialport,chardev=agent,name=org.orbit.agent", "-serial", "file:\(workspace.appendingPathComponent("boot.log").path)"]
                // All executable code was embedded at build time. Only guest data lives in Documents.
                let strings = argv.map { strdup($0) }
                defer { strings.forEach { free($0) } }
                let pointers = strings.map { UnsafePointer<CChar>($0) }
                let result = pointers.withUnsafeBufferPointer { buffer in library.path.withCString { OrbitQEMUStart($0, Int32(argv.count), buffer.baseAddress) } }
                guard result == 0 else { throw AgentError.unavailable(String(cString: OrbitQEMUError())) }
                started = true; status = "Booting the local Linux computer…"
                let desktop = LocalDesktopComputer(nonce: nonce)
                computer = desktop
                // Bounded readiness probe. A framebuffer alone does not prove desktop/browser readiness.
                for _ in 0..<120 {
                    try Task.checkCancellation()
                    if OrbitQEMUState() == 4 || OrbitQEMUState() == 3 { throw AgentError.unavailable("QEMU stopped. Export boot.log and relaunch before retrying.") }
                    do {
                        let observation = try await desktop.observe()
                        frame = observation.screenshotPNG
                        if try await desktop.guestReady() {
                            ready = true; status = "Local computer connected · verify the desktop on screen"
                            return
                        }
                    } catch { /* Linux may still be booting. No agent action is dispatched. */ }
                    try await Task.sleep(for: .seconds(2))
                }
                status = "Boot probe timed out. Inspect boot.log; the computer may still be starting."
            } catch { status = error.localizedDescription }
        }
    }
    func refreshFrame() async {
        guard let computer else { return }
        do { frame = try await computer.observe().screenshotPNG } catch { status = error.localizedDescription }
    }
    func presentFrame(_ data: Data) { frame = data }
    /// Explicit Lab action: fixed read-only health checks, not a model-selected command.
    func saveDiagnostics() async throws -> URL {
        guard ready, let computer else { throw AgentError.unavailable("Boot the local computer before saving its report.") }
        let command = #"""
        python3 - <<'ORBIT_REPORT'
        import ctypes as c,json,os,re
        from pathlib import Path
        report={"kind":"Read-only local Linux health check","kernel":list(os.uname())}
        names=set()
        for path in Path('/proc').glob('[0-9]*/comm'):
            try: names.add(path.read_text().strip())
            except OSError: pass
        report['processNames']=sorted(names)[:128]
        report['memory']=Path('/proc/meminfo').read_text()[:2000]
        try:
            x=c.CDLL('libX11.so.6')
            x.XOpenDisplay.argtypes=[c.c_char_p];x.XOpenDisplay.restype=c.c_void_p
            x.XDisplayWidth.argtypes=[c.c_void_p,c.c_int];x.XDisplayWidth.restype=c.c_int
            x.XDisplayHeight.argtypes=[c.c_void_p,c.c_int];x.XDisplayHeight.restype=c.c_int
            x.XCloseDisplay.argtypes=[c.c_void_p]
            d=x.XOpenDisplay(b':0')
            if d:
                report['desktopSize']=[x.XDisplayWidth(d,0),x.XDisplayHeight(d,0)]
                x.XCloseDisplay(d)
            else: report['displayError']='X display unavailable'
        except Exception as error: report['displayError']=type(error).__name__
        logs={}
        for name in ['orbit-desktop.log','orbit-xorg.log','orbit-agent.log']:
            try:
                with Path('/var/log',name).open('rb') as stream:
                    stream.seek(0,2);stream.seek(max(0,stream.tell()-8000))
                    logs[name]=re.sub(r'orbit_nonce=[^\s]+','orbit_nonce=[REDACTED]',stream.read().decode(errors='replace'))
            except OSError as error: logs[name]=type(error).__name__
        report['logTails']=logs
        print(json.dumps(report,indent=2))
        ORBIT_REPORT
        """#
        let result = try await computer.execute(ToolAction(kind: .command, value: command))
        let safe = result.output.replacingOccurrences(of: #"orbit_nonce=[^\s]+"#, with: "orbit_nonce=[REDACTED]", options: .regularExpression)
        let footprint = OrbitPhysicalFootprint()
        let footprintText = footprint > 0 ? String(footprint) : "unavailable"
        let header = "Orbit computer report\nDate: \(ISO8601DateFormatter().string(from: Date()))\nApp physical footprint bytes: \(footprintText)\nThermal state: \(ProcessInfo.processInfo.thermalState.rawValue)\nNo model benchmark is performed by this check.\n\n"
        try FileManager.default.createDirectory(at: workspace, withIntermediateDirectories: true)
        let destination = workspace.appendingPathComponent("computer-report-\(UUID().uuidString).txt")
        try Data((header + safe).utf8).write(to: destination, options: [.atomic])
        return destination
    }
    func resumeCPUIfNeeded() async throws {
        if started { try await QMPControl.command("cont") }
    }
    func pauseCPU() async {
        guard started else { return }
        do { try await QMPControl.command("stop"); status = "Computer CPU paused" }
        catch { status = "Could not confirm computer pause: \(error.localizedDescription)" }
    }
    func resumeCPU() async {
        guard started else { return }
        do { try await QMPControl.command("cont"); status = "Computer CPU running" }
        catch { status = error.localizedDescription }
    }
}

enum QMPControl {
    static func command(_ name: String) async throws {
        guard ["stop", "cont", "system_powerdown"].contains(name) else { throw AgentError.invalidAction }
        let channel = LoopbackChannel(port: 5908)
        try await channel.open()
        defer { channel.close() }
        _ = try await channel.readLine()
        try await channel.send(Data("{\"execute\":\"qmp_capabilities\",\"id\":\"cap\"}\r\n".utf8))
        try await waitForReply("cap", channel: channel)
        let payload = try JSONSerialization.data(withJSONObject: ["execute": name, "id": "control"])
        try await channel.send(payload + Data([13,10]))
        try await waitForReply("control", channel: channel)
    }
    private static func waitForReply(_ id: String, channel: LoopbackChannel) async throws {
        for _ in 0..<32 {
            let data = try await channel.readLine()
            guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw AgentError.invalidAction }
            if object["id"] as? String == id {
                guard object["error"] == nil else { throw AgentError.unavailable("The computer rejected \(id).") }
                return
            }
        }
        throw AgentError.unavailable("No matching computer control reply.")
    }
}
