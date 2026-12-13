import Foundation
import OrbitCore
#if canImport(OrbitMLX)
import OrbitMLX
#endif

enum OpenModelFactory {
    static var isCompiled: Bool {
        #if canImport(OrbitMLX)
        true
        #else
        false
        #endif
    }
    static var directory: URL { URL.documentsDirectory.appendingPathComponent("Orbit/Models/current", isDirectory: true) }
    static var isInstalled: Bool { FileManager.default.fileExists(atPath: directory.appendingPathComponent("orbit-model.json").path) }
    static func make() throws -> any LocalModel {
        #if canImport(OrbitMLX)
        return try MLXLocalModel(directory: directory, metricsURL: URL.documentsDirectory.appendingPathComponent("Orbit/model-metrics.jsonl"))
        #else
        throw AgentError.unavailable("This build does not include MLX. Install the open-model build from the prepared workflow.")
        #endif
    }
}
