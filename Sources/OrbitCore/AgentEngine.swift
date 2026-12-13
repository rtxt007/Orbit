import Foundation

public actor AgentEngine {
    private let computer: any Computer
    private let model: any LocalModel
    private let store: any CheckpointStore
    private let stepLimit: Int
    private var state = RunSnapshot()
    private var generation = 0
    private var busy = false
    private var updatesContinuation: AsyncStream<RunSnapshot>.Continuation?
    private var observationContinuation: AsyncStream<ComputerObservation>.Continuation?

    public init(computer: any Computer, model: any LocalModel, store: any CheckpointStore, stepLimit: Int = 30, initialMemory: [MemoryEntry] = []) {
        self.computer = computer; self.model = model; self.store = store; self.stepLimit = stepLimit
        self.state.memory = initialMemory
    }
    public func snapshot() -> RunSnapshot { state }
    public func updates() -> AsyncStream<RunSnapshot> {
        let pair = AsyncStream.makeStream(of: RunSnapshot.self, bufferingPolicy: .bufferingNewest(1))
        updatesContinuation?.finish()
        updatesContinuation = pair.continuation
        pair.continuation.yield(state)
        return pair.stream
    }
    public func observations() -> AsyncStream<ComputerObservation> {
        let pair = AsyncStream.makeStream(of: ComputerObservation.self, bufferingPolicy: .bufferingNewest(1))
        observationContinuation?.finish()
        observationContinuation = pair.continuation
        return pair.stream
    }
    private func look() async throws -> ComputerObservation {
        let observation = try await computer.observe()
        observationContinuation?.yield(observation)
        return observation
    }

    public func restore() async throws {
        guard !busy, let saved = try await store.load() else { return }
        guard saved.modelID.isEmpty || saved.modelID == model.identifier,
              saved.computerID.isEmpty || saved.computerID == computer.identifier else {
            throw AgentError.unavailable("This run needs its original model and computer before it can resume.")
        }
        state = saved
        state.pending = nil // approvals are tied to a fresh observation, never restored as runnable
        generation += 1
        if saved.inFlight != nil {
            record(.uncertain, AgentError.uncertain.localizedDescription)
        } else if saved.phase != .finished && saved.phase != .idle {
            record(.paused, "Run restored. Inspect and resume when ready.")
        }
        try await persist()
    }

    public func start(goal: String) async throws {
        guard !busy, state.inFlight == nil, [.idle, .finished, .failed, .paused].contains(state.phase), !goal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw AgentError.invalidTransition }
        generation += 1
        let memory = state.memory
        state = RunSnapshot(); state.goal = goal; state.memory = memory
        state.modelID = model.identifier; state.computerID = computer.identifier
        record(.observing, "Looking at the computer.")
        try await persist()
        await advance()
    }

    public func resume() async throws {
        guard !busy, state.inFlight == nil, [.paused, .takeover].contains(state.phase) else { throw AgentError.invalidTransition }
        generation += 1
        state.pending = nil
        record(.observing, "Taking a fresh look after the pause.")
        try await persist()
        await advance()
    }

    /// Invalidates an in-progress model result before any subsequent tool dispatch.
    /// An already executing action cannot be rolled back; its checkpoint remains inFlight.
    public func pause(takeover: Bool = false) async throws {
        generation += 1
        state.pending = nil
        record(takeover ? .takeover : .paused, takeover ? "You have control. The agent is paused." : "Paused. Your place is saved.")
        try await persist()
    }

    public func approve(actionID: UUID, standing: Bool = false) async throws {
        guard !busy, state.phase == .awaitingApproval, let pending = state.pending, pending.action.id == actionID else { throw AgentError.invalidTransition }
        busy = true
        defer { busy = false }
        let epoch = generation
        do {
            let fresh = try await look()
            guard epoch == generation else { return }
            guard fresh.revision == pending.revision else {
                state.pending = nil
                record(.paused, AgentError.staleApproval.localizedDescription)
                try await persist()
                throw AgentError.staleApproval
            }
            if standing {
                state.grants.append(PermissionGrant(computerID: computer.identifier, goal: state.goal, action: pending.action, expiresAt: Date().addingTimeInterval(3600)))
            }
            state.pending = nil
            try await perform(pending.action, epoch: epoch)
        } catch {
            if error is CancellationError {
                record(state.inFlight == nil ? .paused : .uncertain, "Interrupted. Inspect any in-flight action before resuming.")
                try? await persist()
            } else if state.phase != .paused { await fail(error) }
            throw error
        }
        // The next action is a separate call; the UI can pause between steps.
    }

    public func continueRun() async {
        guard state.phase == .checking else { return }
        await advance()
    }

    public func deny() async throws {
        guard state.phase == .awaitingApproval else { throw AgentError.invalidTransition }
        state.pending = nil; generation += 1
        record(.paused, "Action declined. Nothing was executed.")
        try await persist()
    }

    public func resolveUncertain() async throws {
        guard !busy, state.inFlight != nil else { throw AgentError.invalidTransition }
        _ = try await look()
        state.inFlight = nil
        record(.paused, "Interruption acknowledged. Resume will observe again before deciding.")
        try await persist()
    }

    public func addMemory(_ text: String) async throws {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, clean.count <= 2000 else { throw AgentError.invalidAction }
        state.memory.append(MemoryEntry(text: clean))
        try await persist()
    }
    public func forgetMemory(id: UUID) async throws { state.memory.removeAll { $0.id == id }; try await persist() }
    public func revokeGrants() async throws { state.grants = []; try await persist() }

    private func advance() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        let epoch = generation
        do {
            guard state.steps < stepLimit else { throw AgentError.stepLimit }
            record(.observing, "Looking at the computer.")
            let observation = try await look()
            guard epoch == generation else { return }
            try Task.checkCancellation()
            record(.thinking, "Choosing the next action.")
            let start = Date()
            let decision = try await model.decide(ModelContext(goal: state.goal, observation: observation, results: state.results, approvedMemory: state.memory))
            guard epoch == generation else { return }
            try Task.checkCancellation()
            state.events.append(RunEvent(phase: .thinking, message: "Decision ready", latencyMS: Date().timeIntervalSince(start) * 1000))
            switch decision {
            case .ask(let question): record(.paused, question)
            case .finish(let message): record(.finished, message)
            case .act(let action, let explanation):
                try action.validate()
                guard computer.supportedTools.contains(action.kind) else { throw AgentError.unavailable("This computer cannot perform \(action.kind.rawValue) yet.") }
                // No tool, including a read, bypasses initial user approval.
                if state.grants.contains(where: { $0.permits(action, computer: computer.identifier, goal: state.goal, now: Date()) }) {
                    let fresh = try await look()
                    guard epoch == generation else { return }
                    guard fresh.revision == observation.revision else { throw AgentError.staleApproval }
                    try await perform(action, epoch: epoch)
                } else {
                    state.pending = PendingApproval(action: action, explanation: explanation, revision: observation.revision)
                    record(.awaitingApproval, explanation)
                }
            }
            try await persist()
        } catch is CancellationError {
            if epoch == generation { record(state.inFlight == nil ? .paused : .uncertain, "Interrupted. Inspect any in-flight action before resuming."); try? await persist() }
        } catch { if epoch == generation { await fail(error) } }
    }

    private func perform(_ action: ToolAction, epoch: Int) async throws {
        guard epoch == generation else { return }
        try Task.checkCancellation()
        guard state.steps < stepLimit else { throw AgentError.stepLimit }
        state.inFlight = action
        record(.executing, action.summary)
        try await persist() // write-ahead checkpoint; no action if this fails
        guard epoch == generation, !Task.isCancelled else {
            state.inFlight = nil; try await persist(); return
        }
        let start = Date()
        let result = try await computer.execute(action)
        state.results.append(result); state.actions.append(action); state.steps += 1; state.inFlight = nil
        state.events.append(RunEvent(phase: .executing, message: action.summary, latencyMS: Date().timeIntervalSince(start) * 1000))
        try await persist()
        guard epoch == generation, !Task.isCancelled else { return }
        _ = try await look() // success of dispatch is never a completion claim
        guard epoch == generation else { return }
        record(.checking, "Action returned. Checking the result before continuing.")
        try await persist()
    }

    private func record(_ phase: RunPhase, _ message: String) {
        state.phase = phase; state.message = message
        state.events.append(RunEvent(phase: phase, message: message))
        if state.events.count > 500 { state.events.removeFirst(state.events.count - 500) }
        updatesContinuation?.yield(state)
    }
    private func persist() async throws { try await store.save(state) }
    private func fail(_ error: Error) async {
        record(state.inFlight == nil ? .failed : .uncertain, error.localizedDescription)
        try? await persist()
    }
}
