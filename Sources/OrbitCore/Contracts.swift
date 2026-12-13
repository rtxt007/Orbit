import Foundation

public enum ToolKind: String, Codable, Sendable, CaseIterable {
    case click, type, scroll, command, readFile, writeFile
}

/// Coordinates are normalized to [0, 1] of the guest framebuffer, never the phone.
public struct ToolAction: Codable, Sendable, Equatable, Identifiable {
    public var id: UUID
    public var kind: ToolKind
    public var target: String
    public var value: String
    public var x: Double?
    public var y: Double?
    public init(id: UUID = UUID(), kind: ToolKind, target: String = "", value: String = "", x: Double? = nil, y: Double? = nil) {
        self.id = id; self.kind = kind; self.target = target; self.value = value; self.x = x; self.y = y
    }
    public func validate() throws {
        guard target.utf8.count <= 4_096, value.utf8.count <= 65_536 else { throw AgentError.invalidAction }
        if kind == .click || kind == .scroll {
            guard let x, let y, x.isFinite, y.isFinite, (0...1).contains(x), (0...1).contains(y) else { throw AgentError.invalidAction }
        }
        if kind == .readFile || kind == .writeFile {
            guard !target.isEmpty else { throw AgentError.invalidAction }
        }
        if kind == .scroll { guard ["up", "down"].contains(value) else { throw AgentError.invalidAction } }
        if kind == .command { guard !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw AgentError.invalidAction } }
    }
    public var summary: String {
        switch kind {
        case .writeFile: "Save \(target)"
        case .readFile: "Open \(target)"
        case .click: "Click the computer at \(Int((x ?? 0) * 100))%, \(Int((y ?? 0) * 100))%"
        case .type: "Type on the computer"
        case .scroll: "Scroll the computer"
        case .command: "Run a command in the computer"
        }
    }
}

public struct ComputerObservation: Codable, Sendable, Equatable {
    public var revision: String
    public var text: String
    public var screenshotPNG: Data?
    public var capturedAt: Date
    public init(revision: String, text: String, screenshotPNG: Data? = nil, capturedAt: Date = Date()) {
        self.revision = revision; self.text = text; self.screenshotPNG = screenshotPNG; self.capturedAt = capturedAt
    }
}

public struct ToolResult: Codable, Sendable, Equatable {
    public var actionID: UUID
    public var output: String
    public init(actionID: UUID, output: String) { self.actionID = actionID; self.output = output }
}

public enum Decision: Sendable {
    case act(ToolAction, explanation: String)
    case finish(String)
    case ask(String)
}

public struct ModelContext: Sendable {
    public let goal: String
    public let observation: ComputerObservation
    public let results: [ToolResult]
    public let approvedMemory: [MemoryEntry]
}

public protocol LocalModel: Sendable {
    var identifier: String { get }
    func decide(_ context: ModelContext) async throws -> Decision
}

/// The backend and inference host live alongside each other in the iOS app.
/// A shell/files backend is a diagnostic, never a substitute for the graphical guest.
public protocol Computer: Sendable {
    var identifier: String { get }
    var supportedTools: Set<ToolKind> { get }
    func observe() async throws -> ComputerObservation
    func execute(_ action: ToolAction) async throws -> ToolResult
}

public enum AgentError: Error, LocalizedError, Sendable {
    case unavailable(String), invalidAction, invalidTransition, staleApproval, pathEscape, stepLimit, uncertain
    public var errorDescription: String? {
        switch self {
        case .unavailable(let reason): reason
        case .invalidAction: "The proposed action was invalid. Nothing was executed."
        case .invalidTransition: "This action is unavailable in the current state."
        case .staleApproval: "The computer changed. Review a fresh action before continuing."
        case .pathEscape: "The file must stay inside this computer’s workspace."
        case .stepLimit: "The action budget is exhausted. Review the run before continuing."
        case .uncertain: "An action may have happened before the interruption. Inspect the computer before retrying."
        }
    }
}

public struct MemoryEntry: Codable, Identifiable, Sendable, Equatable {
    public var id: UUID = UUID()
    public var text: String
    public var approvedAt: Date
    public init(text: String, approvedAt: Date = Date()) { self.text = text; self.approvedAt = approvedAt }
}

public struct PermissionGrant: Codable, Sendable, Equatable, Identifiable {
    public var id: UUID = UUID()
    public var computerID: String
    public var goal: String
    public var action: ToolAction
    public var expiresAt: Date
    public init(computerID: String, goal: String, action: ToolAction, expiresAt: Date) {
        self.computerID = computerID; self.goal = goal; self.action = action; self.expiresAt = expiresAt
    }
    public func permits(_ candidate: ToolAction, computer: String, goal: String, now: Date) -> Bool {
        // Deliberately exact. General procedures require separate review, never a success counter.
        computerID == computer && self.goal == goal && now < expiresAt &&
        action.kind == candidate.kind && action.target == candidate.target && action.value == candidate.value &&
        action.x == candidate.x && action.y == candidate.y
    }
}

public enum RunPhase: String, Codable, Sendable {
    case idle, observing, thinking, awaitingApproval, executing, checking, paused, takeover, finished, failed, uncertain
}

public struct PendingApproval: Codable, Sendable, Equatable {
    public var action: ToolAction
    public var explanation: String
    public var revision: String
    public init(action: ToolAction, explanation: String, revision: String) {
        self.action = action; self.explanation = explanation; self.revision = revision
    }
}

public struct RunEvent: Codable, Identifiable, Sendable, Equatable {
    public var id: UUID = UUID()
    public var date: Date = Date()
    public var phase: RunPhase
    public var message: String
    public var latencyMS: Double?
    public init(phase: RunPhase, message: String, latencyMS: Double? = nil) {
        self.phase = phase; self.message = message; self.latencyMS = latencyMS
    }
}

public struct RunSnapshot: Codable, Sendable {
    public var schema = 1
    public var id: UUID = UUID()
    public var goal = ""
    public var phase: RunPhase = .idle
    public var modelID = ""
    public var computerID = ""
    public var pending: PendingApproval?
    public var inFlight: ToolAction?
    public var results: [ToolResult] = []
    public var actions: [ToolAction] = []
    public var events: [RunEvent] = []
    public var grants: [PermissionGrant] = []
    public var memory: [MemoryEntry] = []
    public var steps = 0
    public var message = "Ready when you are."
    public init() {}
}
