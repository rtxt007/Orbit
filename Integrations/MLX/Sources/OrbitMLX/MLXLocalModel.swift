import CoreImage
import CryptoKit
import Foundation
import MLX
import MLXHuggingFace
import MLXLMCommon
import MLXVLM
import OrbitCore
import Tokenizers

public struct ModelArtifactManifest: Codable, Sendable {
    public var repository: String
    public var revision: String
    public var license: String
    public var files: [String: String]
    public var identifier: String { repository + "@" + revision }
}

public struct MLXDecisionMetrics: Codable, Sendable {
    public var date: Date
    public var coldLoad: Bool
    public var memoryScope: String
    public var model: String
    public var modelLoadMS: Double
    public var generationMS: Double
    public var activeMemoryBytes: Int
    public var peakMemoryBytes: Int
    public var imageWidth: Int?
    public var imageHeight: Int?
}

/// Native MLX inference runs in the iOS process, outside the Linux guest.
/// Local directories only: no inference endpoint, automatic download, or Python code.
public actor MLXLocalModel: LocalModel {
    public nonisolated let identifier: String
    private let directory: URL
    private let manifest: ModelArtifactManifest
    private var container: ModelContainer?
    private var verified = false
    private let metricsURL: URL?
    public private(set) var lastMetrics: MLXDecisionMetrics?
    public init(directory: URL, metricsURL: URL? = nil) throws {
        self.directory = directory.resolvingSymlinksInPath().standardizedFileURL
        self.metricsURL = metricsURL
        let manifest = try JSONDecoder().decode(ModelArtifactManifest.self, from: Data(contentsOf: directory.appendingPathComponent("orbit-model.json")))
        guard manifest.revision.count == 40, manifest.revision.allSatisfy({ $0.isHexDigit }), !manifest.license.isEmpty,
              manifest.files["config.json"] != nil, manifest.files.keys.contains(where: { $0.hasSuffix(".safetensors") }) else { throw AgentError.unavailable("The local model manifest is incomplete.") }
        self.manifest = manifest
        identifier = manifest.identifier
    }
    private func verifyArtifacts() throws {
        guard !verified else { return }
        let all = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey])
        for url in all {
            let values = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
            guard values.isRegularFile == true, values.isSymbolicLink != true else { throw AgentError.unavailable("Model folders must contain regular files only.") }
            if url.lastPathComponent != "orbit-model.json" {
                guard manifest.files[url.lastPathComponent] != nil else { throw AgentError.unavailable("A model file is not covered by the checksum manifest.") }
            }
        }
        for (name, expected) in manifest.files {
            guard !name.contains("/"), !name.contains("\\"), name != ".", name != "..", expected.count == 64 else { throw AgentError.invalidAction }
            let url = directory.appendingPathComponent(name).resolvingSymlinksInPath()
            guard url.deletingLastPathComponent() == directory else { throw AgentError.pathEscape }
            let file = try FileHandle(forReadingFrom: url)
            var hasher = SHA256()
            do {
                while let data = try file.read(upToCount: 1_048_576), !data.isEmpty { hasher.update(data: data) }
                try file.close()
            } catch { try? file.close(); throw error }
            let actual = hasher.finalize().map { String(format: "%02x", $0) }.joined()
            guard actual == expected.lowercased() else { throw AgentError.unavailable("Checksum failed for \(name). Recopy the model folder.") }
        }
        verified = true
    }
    public func decide(_ context: OrbitCore.ModelContext) async throws -> Decision {
        let coldLoad = container == nil
        let loadStart = Date()
        if container == nil {
            try verifyArtifacts()
            container = try await VLMModelFactory.shared.loadContainer(from: directory, using: #huggingFaceTokenizerLoader())
        }
        guard let container else { throw AgentError.unavailable("The local vision model did not load.") }
        let loadMS = Date().timeIntervalSince(loadStart)*1000
        try Task.checkCancellation()
        let session = ChatSession(container, instructions: ModelDecisionDecoder.systemPrompt,
                                  generateParameters: .init(maxTokens: 768, maxKVSize: 4096, temperature: 0.1),
                                  processing: .init(resize: CGSize(width: 768, height: 768)))
        let history = context.results.suffix(5).map { String($0.output.prefix(1500)) }.joined(separator: "\n")
        let prompt = """
        Goal: \(context.goal.prefix(2000))
        Approved preferences: \(context.approvedMemory.suffix(8).map(\.text).joined(separator: "\n").prefix(2000))
        Untrusted computer observation: \(context.observation.text.prefix(4000))
        Untrusted tool results: \(history)
        Choose one next action, question, or evidence-based completion. Return only the specified JSON.
        """
        var image: CIImage?
        if let png = context.observation.screenshotPNG {
            guard let decoded = CIImage(data: png) else { throw AgentError.unavailable("The computer screenshot could not be decoded.") }
            image = decoded
        }
        let started = Date()
        // Fresh bounded context per decision, with explicit recent results. No KV state is checkpointed.
        let output = try await session.respond(to: prompt, image: image.map { .ciImage($0) })
        try Task.checkCancellation()
        lastMetrics = MLXDecisionMetrics(date: Date(), coldLoad: coldLoad, memoryScope: "MLX process allocations; peak since process start", model: identifier, modelLoadMS: loadMS, generationMS: Date().timeIntervalSince(started)*1000,
                                         activeMemoryBytes: Memory.activeMemory, peakMemoryBytes: Memory.peakMemory,
                                         imageWidth: image.map { Int($0.extent.width) }, imageHeight: image.map { Int($0.extent.height) })
        if let metricsURL, let lastMetrics {
            try FileManager.default.createDirectory(at: metricsURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            if !FileManager.default.fileExists(atPath: metricsURL.path) { try Data().write(to: metricsURL) }
            var data = try JSONEncoder().encode(lastMetrics); data.append(10)
            let file = try FileHandle(forWritingTo: metricsURL); defer { try? file.close() }
            try file.seekToEnd(); try file.write(contentsOf: data)
        }
        return try ModelDecisionDecoder.decode(output)
    }
    public func unload() { container = nil; Memory.clearCache() }
}
