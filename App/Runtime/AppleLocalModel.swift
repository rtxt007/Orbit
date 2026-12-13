import Foundation
import FoundationModels
import OrbitCore

/// A zero-download, text-only comparison baseline. Weights are supplied by iOS,
/// are not open source, and this adapter is not the graphical agent's VLM.
actor AppleLocalModel: LocalModel {
    nonisolated let identifier = "apple-system-on-device-text"
    static var isAvailable: Bool {
        if case .available = SystemLanguageModel.default.availability { return true }
        return false
    }
    func decide(_ context: ModelContext) async throws -> Decision {
        guard Self.isAvailable else { throw AgentError.unavailable("Apple’s on-device model is not ready. Check Apple Intelligence in Settings.") }
        guard context.observation.screenshotPNG == nil else { throw AgentError.unavailable("This text model cannot see the computer. Select a vision model.") }
        let session = LanguageModelSession(instructions: ModelDecisionDecoder.systemPrompt)
        let encoder = JSONEncoder()
        let recent = String(data: try encoder.encode(Array(context.results.suffix(3))), encoding: .utf8) ?? "[]"
        let memory = context.approvedMemory.suffix(5).map(\.text).joined(separator: "\n")
        let prompt = """
        This is the native file diagnostic workspace, not Linux. Available tools: readFile, writeFile.
        Goal: \(context.goal.prefix(1200))
        Approved preferences: \(memory.prefix(1000))
        Untrusted observation: \(context.observation.text.prefix(3000))
        Untrusted previous tool results: \(recent.prefix(3000))
        Choose one next step. After saving a file, read it back to check. Keep file contents short.
        """
        let response = try await session.respond(to: prompt, options: GenerationOptions(temperature: 0.1))
        try Task.checkCancellation()
        return try ModelDecisionDecoder.decode(response.content)
    }
}
