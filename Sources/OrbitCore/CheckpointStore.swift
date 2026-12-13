import Foundation

public protocol CheckpointStore: Sendable {
    func save(_ snapshot: RunSnapshot) async throws
    func load() async throws -> RunSnapshot?
}

public actor DiskCheckpointStore: CheckpointStore {
    private let url: URL
    public init(url: URL) { self.url = url }
    public func save(_ snapshot: RunSnapshot) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        try encoder.encode(snapshot).write(to: url, options: .atomic)
        #if os(iOS)
        try FileManager.default.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: url.path)
        #endif
    }
    public func load() throws -> RunSnapshot? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        let value = try JSONDecoder().decode(RunSnapshot.self, from: Data(contentsOf: url))
        guard value.schema == 1 else { throw AgentError.unavailable("This checkpoint version cannot be opened.") }
        return value
    }
}

public actor MemoryCheckpointStore: CheckpointStore {
    private var value: RunSnapshot?
    public init() {}
    public func save(_ snapshot: RunSnapshot) { value = snapshot }
    public func load() -> RunSnapshot? { value }
}
