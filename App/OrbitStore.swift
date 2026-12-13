import Foundation
import Observation
import OrbitCore

enum ModelChoice: String, CaseIterable, Identifiable {
    case diagnostic = "File check · no AI"
    case apple = "Apple · on-device text"
    case mlx = "Open model · native MLX"
    var id: String { rawValue }
}
enum ComputerChoice: String, CaseIterable, Identifiable {
    case files = "Native files · diagnostic"
    case desktop = "Local Linux computer"
    var id: String { rawValue }
}

@MainActor @Observable
final class OrbitStore {
    var snapshot = RunSnapshot()
    var goal = ""
    var modelChoice: ModelChoice = .diagnostic
    var computerChoice: ComputerChoice = .files
    var error: String?
    var loading = false
    var commandBusy = false
    var memoryDraft = ""
    var isDesignPreview = false
    var procedures: [ApprovedProcedure] = []
    private var engine: AgentEngine?
    private var runner: Task<Void, Never>?
    private var watcher: Task<Void, Never>?
    private var frameWatcher: Task<Void, Never>?
    let directory = URL.documentsDirectory.appendingPathComponent("Orbit", isDirectory: true)
    var checkpointURL: URL { directory.appendingPathComponent("run.json") }
    var proceduresURL: URL { directory.appendingPathComponent("procedures.json") }
    var filesURL: URL { directory.appendingPathComponent("Files", isDirectory: true) }
    var appleAvailable: Bool { AppleLocalModel.isAvailable }
    var openModelReady: Bool { OpenModelFactory.isCompiled && OpenModelFactory.isInstalled }
    var runModelLabel: String {
        if snapshot.modelID.hasPrefix("fixed-file-check") { return "File check · no AI" }
        if snapshot.modelID.hasPrefix("procedure/") { return "Reviewed procedure" }
        if snapshot.modelID == "apple-system-on-device-text" { return "Apple on-device text" }
        return snapshot.modelID.isEmpty ? "No model selected" : "Open model · MLX"
    }
    var isActive: Bool { [.observing, .thinking, .executing, .checking, .awaitingApproval].contains(snapshot.phase) }

    init(preview: Bool = false) { isDesignPreview = preview }

    func load() async {
        guard !isDesignPreview, engine == nil else { return }
        loading = true; defer { loading = false }
        do {
            let store = DiskCheckpointStore(url: checkpointURL)
            let saved = try await store.load()
            if let saved { snapshot = saved }
            if FileManager.default.fileExists(atPath: proceduresURL.path) {
                procedures = try JSONDecoder().decode([ApprovedProcedure].self, from: Data(contentsOf: proceduresURL))
            }
            if let id = saved?.modelID, id.contains("@") { modelChoice = .mlx }
            else { modelChoice = saved?.modelID == "apple-system-on-device-text" ? .apple : .diagnostic }
            computerChoice = saved?.computerID == "embedded-qemu-local-rfb" ? .desktop : .files
            if computerChoice == .desktop && !EmbeddedComputerHost.shared.ready {
                snapshot.pending = nil
                snapshot.phase = snapshot.inFlight == nil ? .paused : .uncertain
                snapshot.message = "Boot the original local computer and install its model before resuming. No interrupted action will be replayed automatically."
                return
            }
            let restoredName = saved?.modelID.hasPrefix("fixed-file-check-no-ai/") == true ? String(saved!.modelID.dropFirst("fixed-file-check-no-ai/".count)) : "hello-orbit.txt"
            if let saved, let procedure = procedures.first(where: { "procedure/" + $0.id.uuidString == saved.modelID }) {
                engine = try makeProcedureEngine(procedure)
            } else { engine = try makeEngine(filename: restoredName) }
            await watch()
            try await engine?.restore()
            await refresh()
        } catch { self.error = "Could not open your saved workspace. \(error.localizedDescription)" }
    }
    private func makeEngine(filename: String = "hello-orbit.txt") throws -> AgentEngine {
        let computer: any Computer
        if computerChoice == .desktop {
            guard modelChoice == .mlx, EmbeddedComputerHost.shared.ready, let desktop = EmbeddedComputerHost.shared.computer else {
                throw AgentError.unavailable("Boot the embedded computer and select an open vision model first.")
            }
            computer = desktop
        } else { computer = try FileComputer(root: filesURL) }
        let model: any LocalModel
        switch modelChoice {
        case .diagnostic: model = FileDiagnosticModel(filename: filename)
        case .apple: model = AppleLocalModel()
        case .mlx: model = try OpenModelFactory.make()
        }
        return AgentEngine(computer: computer, model: model, store: DiskCheckpointStore(url: checkpointURL), initialMemory: snapshot.memory)
    }
    func start() {
        guard !commandBusy, !isActive, snapshot.inFlight == nil else { return }
        error = nil
        if modelChoice != .diagnostic && goal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            error = "Describe what you’d like to do with local text files."; return
        }
        if modelChoice == .apple && !appleAvailable { error = "Apple’s on-device model is not ready on this phone."; return }
        if modelChoice == .mlx && !openModelReady { error = "Install an open-model build and copy a verified model folder into Orbit/Models/current. See the included setup guide."; return }
        if computerChoice == .desktop && (modelChoice != .mlx || !EmbeddedComputerHost.shared.ready) { error = "The local desktop needs a running computer and an open vision model."; return }
        runner = Task {
            commandBusy = true; defer { commandBusy = false }
            do {
                // A unique file makes repeated checks non-destructive.
                let file = "hello-\(UUID().uuidString.prefix(8).lowercased()).txt"
                engine = try makeEngine(filename: file)
                await watch()
                let text = modelChoice == .diagnostic ? "Save and reopen a local test file" : goal
                try await engine?.start(goal: text)
                await pump()
            } catch { self.error = error.localizedDescription; await refresh() }
        }
    }
    func approve(standing: Bool) {
        guard !commandBusy, let pending = snapshot.pending else { return }
        runner = Task {
            commandBusy = true; defer { commandBusy = false }
            do {
                try await engine?.approve(actionID: pending.action.id, standing: standing)
                await pump()
            } catch { self.error = error.localizedDescription; await refresh() }
        }
    }
    func deny() async {
        do { try await engine?.deny(); await refresh() } catch { self.error = error.localizedDescription }
    }
    func pause(takeover: Bool = false) async {
        do {
            try await engine?.pause(takeover: takeover)
            await refresh()
            if snapshot.inFlight == nil { runner?.cancel() }
        } catch { self.error = error.localizedDescription }
    }
    func pauseForBackground() async {
        guard isActive || commandBusy else { return }
        await pause()
    }
    func resume() {
        guard !commandBusy else { return }
        runner = Task {
            commandBusy = true; defer { commandBusy = false }
            do {
                if engine == nil { engine = try makeEngine(); await watch(); try await engine?.restore() }
                try await EmbeddedComputerHost.shared.resumeCPUIfNeeded()
                try await engine?.resume(); await pump()
            } catch { self.error = error.localizedDescription; await refresh() }
        }
    }
    func resolve() async {
        do { try await engine?.resolveUncertain(); await refresh() } catch { self.error = error.localizedDescription }
    }
    func remember() async {
        do { try await engine?.addMemory(memoryDraft); memoryDraft = ""; await refresh() } catch { self.error = error.localizedDescription }
    }
    func forget(_ entry: MemoryEntry) async {
        do { try await engine?.forgetMemory(id: entry.id); await refresh() } catch { self.error = error.localizedDescription }
    }
    func revoke() async {
        do { try await engine?.revokeGrants(); await refresh() } catch { self.error = error.localizedDescription }
    }
    func saveProcedure(name: String) async {
        do {
            let value = try ApprovedProcedure(name: name, computerID: snapshot.computerID, actions: snapshot.actions)
            procedures.append(value)
            try persistProcedures()
        } catch { self.error = error.localizedDescription }
    }
    func removeProcedure(_ procedure: ApprovedProcedure) {
        procedures.removeAll { $0.id == procedure.id }
        do { try persistProcedures() } catch { self.error = error.localizedDescription }
    }
    func runProcedure(_ procedure: ApprovedProcedure) {
        guard !commandBusy, !isActive, snapshot.inFlight == nil else { return }
        runner = Task {
            commandBusy = true; defer { commandBusy = false }
            do {
                engine = try makeProcedureEngine(procedure)
                await watch()
                try await engine?.start(goal: procedure.name)
                await pump()
            } catch { self.error = error.localizedDescription; await refresh() }
        }
    }
    private func makeProcedureEngine(_ procedure: ApprovedProcedure) throws -> AgentEngine {
        let computer = try FileComputer(root: filesURL)
        guard procedure.computerID == computer.identifier else { throw AgentError.unavailable("This procedure needs its original computer.") }
        return AgentEngine(computer: computer, model: ProcedureModel(procedure: procedure), store: DiskCheckpointStore(url: checkpointURL), initialMemory: snapshot.memory)
    }
    private func persistProcedures() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(procedures).write(to: proceduresURL, options: .atomic)
        try FileManager.default.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: proceduresURL.path)
    }
    private func watch() async {
        watcher?.cancel()
        frameWatcher?.cancel()
        guard let engine else { return }
        let stream = await engine.updates()
        watcher = Task { @MainActor in
            for await value in stream {
                guard !Task.isCancelled else { return }
                snapshot = value
                NativeTelemetry.shared.record(phase: value.phase.rawValue, run: value.id.uuidString, model: value.modelID, computer: value.computerID)
            }
        }
        let frames = await engine.observations()
        frameWatcher = Task { @MainActor in
            for await observation in frames {
                guard !Task.isCancelled else { return }
                if let png = observation.screenshotPNG { EmbeddedComputerHost.shared.presentFrame(png) }
            }
        }
    }
    private func pump() async {
        await refresh()
        while snapshot.phase == .checking && !Task.isCancelled {
            await engine?.continueRun()
            await refresh()
        }
    }
    private func refresh() async { if let engine { snapshot = await engine.snapshot() } }
}
