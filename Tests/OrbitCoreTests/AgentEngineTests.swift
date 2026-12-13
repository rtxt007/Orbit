import XCTest
@testable import OrbitCore

@MainActor
final class AgentEngineTests: XCTestCase {
    private func temporaryRoot() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString) }

    func testFileDiagnosticRequiresBothApprovalsAndVerifiesRealContents() async throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let computer = try FileComputer(root: root)
        let engine = AgentEngine(computer: computer, model: FileDiagnosticModel(), store: MemoryCheckpointStore())
        try await engine.start(goal: "File diagnostic")
        var state = await engine.snapshot()
        XCTAssertEqual(state.phase, .awaitingApproval)
        XCTAssertFalse(FileManager.default.fileExists(atPath: root.appendingPathComponent("hello-orbit.txt").path))
        try await engine.approve(actionID: XCTUnwrap(state.pending).action.id)
        await engine.continueRun()
        state = await engine.snapshot()
        XCTAssertEqual(state.phase, .awaitingApproval)
        XCTAssertEqual(state.pending?.action.kind, .readFile)
        try await engine.approve(actionID: XCTUnwrap(state.pending).action.id)
        await engine.continueRun()
        state = await engine.snapshot()
        XCTAssertEqual(state.phase, .finished)
        XCTAssertEqual(state.steps, 2)
        XCTAssertEqual(try String(contentsOf: root.appendingPathComponent("hello-orbit.txt"), encoding: .utf8), FileDiagnosticModel().contents)
    }

    func testChangedObservationInvalidatesApproval() async throws {
        let computer = MutableComputer()
        let engine = AgentEngine(computer: computer, model: OneAction(), store: MemoryCheckpointStore())
        try await engine.start(goal: "test")
        let pending = await engine.snapshot().pending
        await computer.change()
        do { try await engine.approve(actionID: XCTUnwrap(pending).action.id); XCTFail("Stale approval executed") } catch {}
        let count = await computer.executions
        XCTAssertEqual(count, 0)
        let phase = await engine.snapshot().phase
        XCTAssertEqual(phase, .paused)
    }

    func testDenialDoesNotDispatch() async throws {
        let computer = MutableComputer()
        let engine = AgentEngine(computer: computer, model: OneAction(), store: MemoryCheckpointStore())
        try await engine.start(goal: "test")
        try await engine.deny()
        let state = await engine.snapshot()
        let count = await computer.executions
        XCTAssertEqual(state.phase, .paused)
        XCTAssertNil(state.pending)
        XCTAssertEqual(count, 0)
    }

    func testTakeoverDiscardsLateInference() async throws {
        let model = GatedModel()
        let computer = MutableComputer()
        let engine = AgentEngine(computer: computer, model: model, store: MemoryCheckpointStore())
        let run = Task { try await engine.start(goal: "test") }
        await model.waitUntilEntered()
        try await engine.pause(takeover: true)
        await model.release()
        try await run.value
        let state = await engine.snapshot()
        let count = await computer.executions
        XCTAssertEqual(state.phase, .takeover)
        XCTAssertNil(state.pending)
        XCTAssertEqual(count, 0)
    }

    func testWriteAheadFailurePreventsExecution() async throws {
        let computer = MutableComputer()
        let store = FailingStore()
        let engine = AgentEngine(computer: computer, model: OneAction(), store: store)
        try await engine.start(goal: "test")
        let pending = await engine.snapshot().pending
        await store.failWrites()
        do { try await engine.approve(actionID: XCTUnwrap(pending).action.id); XCTFail("Expected checkpoint failure") } catch {}
        let count = await computer.executions
        XCTAssertEqual(count, 0)
    }

    func testCancellationDiscardsLateModelResult() async throws {
        let model = GatedModel()
        let computer = MutableComputer()
        let engine = AgentEngine(computer: computer, model: model, store: MemoryCheckpointStore())
        let run = Task { try await engine.start(goal: "test") }
        await model.waitUntilEntered()
        run.cancel()
        await model.release()
        try await run.value
        let state = await engine.snapshot()
        let count = await computer.executions
        XCTAssertEqual(state.phase, .paused)
        XCTAssertNil(state.pending)
        XCTAssertEqual(count, 0)
    }

    func testProcedureReplaysExactReviewedActionAndRequiresFinalInspection() async throws {
        let action = ToolAction(kind: .readFile, target: "note.txt")
        let procedure = try ApprovedProcedure(name: "Read note", computerID: "files", actions: [action])
        let model = ProcedureModel(procedure: procedure)
        let context = ModelContext(goal: "Read note", observation: ComputerObservation(revision: "one", text: "note.txt"), results: [], approvedMemory: [])
        guard case .act(let replay, _) = try await model.decide(context) else { return XCTFail("Expected reviewed action") }
        XCTAssertEqual(replay.target, "note.txt")
        XCTAssertEqual(replay.kind, .readFile)
        XCTAssertNotEqual(replay.id, action.id)
        let after = ModelContext(goal: "Read note", observation: context.observation, results: [ToolResult(actionID: replay.id, output: "read")], approvedMemory: [])
        guard case .ask = try await model.decide(after) else { return XCTFail("Procedure claimed independently verified completion") }
    }

    func testRecoveryNeverReplaysInFlightAction() async throws {
        let store = MemoryCheckpointStore()
        var saved = RunSnapshot()
        saved.phase = .executing
        saved.inFlight = ToolAction(kind: .click, x: 0.5, y: 0.5)
        await store.save(saved)
        let computer = MutableComputer()
        let engine = AgentEngine(computer: computer, model: OneAction(), store: store)
        try await engine.restore()
        let state = await engine.snapshot()
        XCTAssertEqual(state.phase, .uncertain)
        do { try await engine.resume(); XCTFail("Uncertain action resumed") } catch {}
        let count = await computer.executions
        XCTAssertEqual(count, 0)
    }

    func testStepBudgetStopsFurtherActions() async throws {
        let engine = AgentEngine(computer: MutableComputer(), model: OneAction(), store: MemoryCheckpointStore(), stepLimit: 1)
        try await engine.start(goal: "test")
        let pending = await engine.snapshot().pending
        try await engine.approve(actionID: XCTUnwrap(pending).action.id)
        await engine.continueRun()
        let state = await engine.snapshot()
        XCTAssertEqual(state.phase, .failed)
        XCTAssertEqual(state.steps, 1)
    }

    func testTraversalAndSymlinkEscapeAreRejected() async throws {
        let root = temporaryRoot()
        let outside = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root); try? FileManager.default.removeItem(at: outside) }
        let computer = try FileComputer(root: root)
        try FileManager.default.createDirectory(at: outside, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: root.appendingPathComponent("escape"), withDestinationURL: outside)
        for path in ["../outside.txt", "escape/outside.txt", "/tmp/outside.txt"] {
            do { _ = try await computer.execute(ToolAction(kind: .writeFile, target: path, value: "no")); XCTFail("Escape allowed: \(path)") } catch {}
        }
    }

    func testGrantIsExactScopedAndExpires() {
        let now = Date()
        let action = ToolAction(kind: .writeFile, target: "draft.txt", value: "one")
        let grant = PermissionGrant(computerID: "local", goal: "test", action: action, expiresAt: now.addingTimeInterval(60))
        XCTAssertTrue(grant.permits(action, computer: "local", goal: "test", now: now))
        XCTAssertFalse(grant.permits(ToolAction(kind: .writeFile, target: "draft.txt", value: "two"), computer: "local", goal: "test", now: now))
        XCTAssertFalse(grant.permits(action, computer: "remote", goal: "test", now: now))
        XCTAssertFalse(grant.permits(action, computer: "local", goal: "other", now: now))
        XCTAssertFalse(grant.permits(action, computer: "local", goal: "test", now: now.addingTimeInterval(61)))
    }

    func testMalformedModelOutputIsRejected() {
        for text in ["click(1,2)", "```json\n{}\n```", "{\"status\":\"action\",\"explanation\":\"go\",\"action\":{\"kind\":\"click\",\"x\":2,\"y\":0.2}}", "{\"status\":\"surprise\",\"explanation\":\"go\"}"] {
            XCTAssertThrowsError(try ModelDecisionDecoder.decode(text))
        }
    }

    func testCheckpointRoundTrip() async throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = DiskCheckpointStore(url: root.appendingPathComponent("run.json"))
        var saved = RunSnapshot(); saved.goal = "Local test"; saved.memory = [MemoryEntry(text: "Use plain language")]
        try await store.save(saved)
        let loaded = try await store.load()
        XCTAssertEqual(loaded?.id, saved.id)
        XCTAssertEqual(loaded?.memory, saved.memory)
    }
}

private struct OneAction: LocalModel {
    let identifier = "test"
    func decide(_ context: ModelContext) async throws -> Decision { .act(ToolAction(kind: .click, x: 0.5, y: 0.5), explanation: "Test click") }
}
private actor MutableComputer: Computer {
    nonisolated let identifier = "test"
    nonisolated let supportedTools: Set<ToolKind> = [.click]
    var executions = 0
    var revision = "one"
    func change() { revision = "two" }
    func observe() -> ComputerObservation { ComputerObservation(revision: revision, text: revision) }
    func execute(_ action: ToolAction) -> ToolResult { executions += 1; return ToolResult(actionID: action.id, output: "ok") }
}
private actor GatedModel: LocalModel {
    nonisolated let identifier = "gated"
    var entered = false
    var continuation: CheckedContinuation<Void, Never>?
    func decide(_ context: ModelContext) async throws -> Decision {
        entered = true
        await withCheckedContinuation { continuation = $0 }
        return .act(ToolAction(kind: .click, x: 0.5, y: 0.5), explanation: "Late action")
    }
    func waitUntilEntered() async { while !entered { await Task.yield() } }
    func release() { continuation?.resume(); continuation = nil }
}
private actor FailingStore: CheckpointStore {
    var shouldFail = false
    func failWrites() { shouldFail = true }
    func save(_ snapshot: RunSnapshot) throws { if shouldFail { throw AgentError.unavailable("Disk full") } }
    func load() -> RunSnapshot? { nil }
}
