import Foundation

/// Real native sandbox I/O used solely to validate the controller without a VM/model.
public actor FileComputer: Computer {
    public nonisolated let identifier = "native-file-diagnostic"
    public nonisolated let supportedTools: Set<ToolKind> = [.readFile, .writeFile]
    private let root: URL
    public init(root: URL) throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        self.root = root.resolvingSymlinksInPath().standardizedFileURL
    }
    private func safeURL(_ relative: String) throws -> URL {
        guard !relative.hasPrefix("/"), !relative.contains("\\"), !relative.split(separator: "/").contains(".."), !relative.contains("\0") else { throw AgentError.pathEscape }
        // Resolve each existing parent explicitly. Foundation on Linux can leave a
        // symlinked parent unresolved when the final filename does not exist yet.
        var componentURL = root
        for component in relative.split(separator: "/") {
            componentURL.appendPathComponent(String(component))
            let attributes = try? FileManager.default.attributesOfItem(atPath: componentURL.path)
            if attributes?[.type] as? FileAttributeType == .typeSymbolicLink { throw AgentError.pathEscape }
        }
        let result = root.appendingPathComponent(relative).resolvingSymlinksInPath().standardizedFileURL
        guard result.path.hasPrefix(root.path + "/"), result != root else { throw AgentError.pathEscape }
        return result
    }
    public func observe() throws -> ComputerObservation {
        let names = try FileManager.default.contentsOfDirectory(atPath: root.path).sorted()
        guard names.count <= 100 else { throw AgentError.unavailable("The file diagnostic supports at most 100 files. Move older diagnostic files out before continuing.") }
        var entries: [String] = []
        for name in names.prefix(100) {
            let url = try safeURL(name)
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            guard ((attributes[.size] as? NSNumber)?.intValue ?? 0) <= 65_536 else { throw AgentError.unavailable("A diagnostic file is too large to observe safely.") }
            let bytes = try Data(contentsOf: url)
            entries.append("\(name)|\(bytes.base64EncodedString())")
        }
        let listing = entries.joined(separator: "\n")
        return ComputerObservation(revision: listing, text: "Native file diagnostic. Files:\n" + names.joined(separator: "\n"))
    }
    public func execute(_ action: ToolAction) throws -> ToolResult {
        try action.validate()
        let url = try safeURL(action.target)
        switch action.kind {
        case .writeFile:
            guard !FileManager.default.fileExists(atPath: url.path) else { throw AgentError.unavailable("This diagnostic will not overwrite an existing file.") }
            try Data(action.value.utf8).write(to: url, options: .withoutOverwriting)
            return ToolResult(actionID: action.id, output: "Saved \(action.target).")
        case .readFile:
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            guard ((attributes[.size] as? NSNumber)?.intValue ?? 0) <= 65_536 else { throw AgentError.unavailable("File exceeds the diagnostic read limit.") }
            let data = try Data(contentsOf: url)
            guard let text = String(data: data, encoding: .utf8) else { throw AgentError.unavailable("This diagnostic reads UTF-8 text files.") }
            return ToolResult(actionID: action.id, output: text)
        default: throw AgentError.unavailable("The file diagnostic has no browser, desktop or terminal.")
        }
    }
}

/// This is a fixed diagnostic procedure, NOT a language model or arbitrary goal agent.
public struct FileDiagnosticModel: LocalModel {
    public let identifier: String
    public let filename: String
    public let contents: String
    public init(filename: String = "hello-orbit.txt", contents: String = "Hello from Orbit. This file was saved and reopened locally.") {
        self.filename = filename; self.contents = contents
        self.identifier = "fixed-file-check-no-ai/" + filename
    }
    public func decide(_ context: ModelContext) async throws -> Decision {
        if context.results.isEmpty {
            return .act(ToolAction(kind: .writeFile, target: filename, value: contents), explanation: "Save a small test file inside Orbit’s local workspace.")
        }
        if context.results.count == 1 {
            return .act(ToolAction(kind: .readFile, target: filename), explanation: "Reopen the file and verify its exact contents.")
        }
        guard context.results.last?.output == contents else { return .ask("The contents did not match. Please inspect the file.") }
        return .finish("Saved, reopened, and verified the local file. This was a fixed diagnostic, without AI.")
    }
}

public struct UnavailableModel: LocalModel {
    public let identifier = "not-installed"
    public init() {}
    public func decide(_ context: ModelContext) async throws -> Decision { throw AgentError.unavailable("Install a compatible local model to run an AI goal.") }
}
