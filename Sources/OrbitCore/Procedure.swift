import Foundation

public struct ApprovedProcedure: Codable, Identifiable, Sendable, Equatable {
    public var id: UUID = UUID()
    public var name: String
    public var computerID: String
    public var actions: [ToolAction]
    public var approvedAt: Date = Date()
    public init(name: String, computerID: String, actions: [ToolAction]) throws {
        guard !name.isEmpty, !actions.isEmpty, actions.count <= 30 else { throw AgentError.invalidAction }
        for action in actions { try action.validate() }
        self.name = name; self.computerID = computerID; self.actions = actions
    }
}

/// Exact replay of user-reviewed actions. The host still observes and asks for approval.
/// A procedure is a deterministic aid, not a trained model or a reliability claim.
public struct ProcedureModel: LocalModel {
    public let procedure: ApprovedProcedure
    public var identifier: String { "procedure/" + procedure.id.uuidString }
    public init(procedure: ApprovedProcedure) { self.procedure = procedure }
    public func decide(_ context: ModelContext) async throws -> Decision {
        let index = context.results.count
        guard index < procedure.actions.count else {
            return .ask("The reviewed procedure’s steps have run. Inspect the result before marking the task complete.")
        }
        var action = procedure.actions[index]
        action.id = UUID()
        return .act(action, explanation: "Reviewed procedure: step \(index+1) of \(procedure.actions.count). Inspect this exact action before continuing.")
    }
}
