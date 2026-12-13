import BackgroundTasks
import CryptoKit
import Foundation
import Observation
import UIKit

/// A bounded CPU-only test. This does not establish background VM or MLX operation.
@MainActor @Observable
final class BackgroundProbe {
    static let shared = BackgroundProbe()
    private(set) var status = "Not tested on this phone"
    private(set) var completed = 0
    private(set) var running = false
    var debuggerAttached = false // tester-supplied, explicitly labeled in the UI/log
    private var worker: Task<Void, Never>?
    private var systemTask: BGContinuedProcessingTask?
    private var registered = false
    private let launchID = UUID().uuidString
    private var identifier: String {
        (Bundle.main.object(forInfoDictionaryKey: "BGTaskSchedulerPermittedIdentifiers") as? [String])?.first ?? "org.orbitlab.local.cpu-probe"
    }
    var logURL: URL { URL.documentsDirectory.appendingPathComponent("background-probe.jsonl") }

    func register() {
        guard !registered else { return }
        registered = BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier, using: nil) { task in
            guard let continued = task as? BGContinuedProcessingTask else { task.setTaskCompleted(success: false); return }
            Task { @MainActor in self.run(continued) }
        }
        append("launch", extra: ["registrationSucceeded": String(registered)])
    }
    func submit() {
        guard registered, !running else { return }
        let request = BGContinuedProcessingTaskRequest(identifier: identifier, title: "Orbit background check", subtitle: "Testing 120 local CPU batches")
        request.strategy = .fail
        // No GPU entitlement is requested by this build; do not imply MLX can run in background.
        do {
            try BGTaskScheduler.shared.submit(request)
            status = "Requested — waiting for iOS"
            append("submitted")
        } catch { status = error.localizedDescription; append("submission-failed", extra: ["error": status]) }
    }
    private func run(_ task: BGContinuedProcessingTask) {
        guard !running else { task.setTaskCompleted(success: false); return }
        running = true; completed = 0; systemTask = task
        task.progress.totalUnitCount = 120
        task.expirationHandler = { Task { @MainActor in self.stop(expired: true) } }
        append("started")
        worker = Task { @MainActor in
            // Real CPU work in a detached task, with one persisted sample per completed batch.
            let data = Data(repeating: 0x5a, count: 1_048_576)
            do {
                for index in 1...120 {
                    try Task.checkCancellation()
                    let checksum = await Task.detached(priority: .utility) { SHA256.hash(data: data).description }.value
                    try Task.checkCancellation()
                    completed = index
                    task.progress.completedUnitCount = Int64(index)
                    status = "\(index) of 120 CPU batches complete"
                    append("batch", extra: ["batch": String(index), "checksum": checksum])
                    try await Task.sleep(for: .seconds(1))
                }
                task.setTaskCompleted(success: true)
                status = "CPU check complete. Inspect the log for background samples."
                append("completed")
                running = false; systemTask = nil; worker = nil
            } catch {
                // stop() owns completion on expiration/user cancellation.
                if running { stop(expired: true) }
            }
        }
    }
    func stop(expired: Bool = false) {
        guard running else { return }
        worker?.cancel(); worker = nil
        systemTask?.setTaskCompleted(success: false); systemTask = nil
        running = false
        status = expired ? "Interrupted by iOS. Partial results saved." : "Stopped. Partial results saved."
        append(expired ? "expired" : "stopped")
    }
    func sceneChanged(_ phase: String) { append("scene", extra: ["scene": phase]) }
    func memoryWarning() { append("memory-warning") }

    private func append(_ event: String, extra: [String: String] = [:]) {
        var record = extra
        record["event"] = event; record["date"] = ISO8601DateFormatter().string(from: Date())
        record["uptime"] = String(ProcessInfo.processInfo.systemUptime)
        record["launchID"] = launchID
        record["applicationState"] = String(UIApplication.shared.applicationState.rawValue)
        record["debuggerAttachedTesterReport"] = String(debuggerAttached)
        record["os"] = ProcessInfo.processInfo.operatingSystemVersionString
        record["thermalState"] = String(ProcessInfo.processInfo.thermalState.rawValue)
        record["lowPower"] = String(ProcessInfo.processInfo.isLowPowerModeEnabled)
        record["gpuRequested"] = "false"
        let footprint = OrbitPhysicalFootprint()
        record["physicalFootprintBytes"] = footprint > 0 ? String(footprint) : "unavailable"
        do {
            var bytes = try JSONEncoder().encode(record); bytes.append(10)
            if !FileManager.default.fileExists(atPath: logURL.path) {
                try Data().write(to: logURL, options: .atomic)
                try FileManager.default.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: logURL.path)
            }
            let handle = try FileHandle(forWritingTo: logURL)
            defer { try? handle.close() }
            try handle.seekToEnd(); try handle.write(contentsOf: bytes); try handle.synchronize()
        } catch { status = "Could not save the probe log: \(error.localizedDescription)" }
    }
}
