import Foundation

/// Content-free resource samples, distinct from the user-exported checkpoint.
@MainActor
final class NativeTelemetry {
    static let shared = NativeTelemetry()
    var url: URL { URL.documentsDirectory.appendingPathComponent("Orbit/resource-metrics.jsonl") }
    func record(phase: String, run: String, model: String, computer: String) {
        let footprint = OrbitPhysicalFootprint()
        let sample: [String: String] = ["date": ISO8601DateFormatter().string(from: Date()), "phase": phase,
                                        "run": run, "model": model, "computer": computer,
                                        "physicalFootprintBytes": footprint > 0 ? String(footprint) : "unavailable",
                                        "thermalState": String(ProcessInfo.processInfo.thermalState.rawValue),
                                        "lowPower": String(ProcessInfo.processInfo.isLowPowerModeEnabled),
                                        "os": ProcessInfo.processInfo.operatingSystemVersionString]
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            if !FileManager.default.fileExists(atPath: url.path) { try Data().write(to: url) }
            var data = try JSONEncoder().encode(sample); data.append(10)
            let handle = try FileHandle(forWritingTo: url); defer { try? handle.close() }
            try handle.seekToEnd(); try handle.write(contentsOf: data)
        } catch { /* Evidence remains absent; never synthesize measurements on failure. */ }
    }
}
