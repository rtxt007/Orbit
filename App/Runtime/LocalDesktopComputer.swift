import Foundation
import Network
import UIKit
import CryptoKit
import OrbitCore

/// Experimental control adapter for QEMU IN THIS APP. No remote host input is accepted.
/// Not selected by the app until the embedded runtime/image integration gate is passed.
actor LocalDesktopComputer: Computer {
    nonisolated let identifier = "embedded-qemu-local-rfb"
    nonisolated let supportedTools: Set<ToolKind> = Set(ToolKind.allCases)
    private let guest: GuestAgentClient
    private var channel: LoopbackChannel?
    private var frame: RawFramebuffer?
    private var working = false
    init(nonce: String) { guest = GuestAgentClient(nonce: nonce) }
    func guestReady() async throws -> Bool { try await guest.ping() }

    private func connect() async throws -> LoopbackChannel {
        if let channel { return channel }
        let socket = LoopbackChannel(port: 5907)
        try await socket.open()
        let version = try await socket.read(12)
        guard version == RFBWire.version else { throw AgentError.unavailable("The local desktop must speak RFB 3.8.") }
        try await socket.send(RFBWire.version)
        let count = Int(try await socket.read(1).first ?? 0)
        guard count > 0, count < 32 else { throw AgentError.unavailable("Desktop security negotiation failed.") }
        let types = try await socket.read(count)
        guard types.contains(1) else { throw AgentError.unavailable("Local desktop must offer loopback-only security type 1.") }
        try await socket.send(Data([1]))
        let securityResult = try await socket.read(4)
        guard try RFBWire.uint32(securityResult) == 0 else { throw AgentError.unavailable("Desktop handshake was rejected.") }
        try await socket.send(Data([1]))
        let header = try await socket.read(24)
        let width = Int(try RFBWire.uint16(header)), height = Int(try RFBWire.uint16(header, at: 2))
        let nameLength = Int(try RFBWire.uint32(header, at: 20))
        guard nameLength < 4096 else { throw AgentError.invalidAction }
        _ = try await socket.read(nameLength)
        frame = try RawFramebuffer(width: width, height: height)
        try await socket.send(RFBWire.pixelFormat)
        try await socket.send(RFBWire.supportedEncodings)
        channel = socket
        return socket
    }

    func observe() async throws -> ComputerObservation {
        guard !working else { throw AgentError.unavailable("The desktop is busy. Wait for the current operation.") }
        working = true; defer { working = false }
        do {
            let socket = try await connect()
            guard var image = frame else { throw AgentError.invalidAction }
            try await socket.send(RFBWire.updateRequest(width: UInt16(image.width), height: UInt16(image.height)))
            var receivedFrame = false
            var messages = 0
            var resizes = 0
            while !receivedFrame {
                try Task.checkCancellation()
                messages += 1
                guard messages <= 128 else { throw AgentError.unavailable("The local display did not return a complete frame.") }
                let type = try await socket.read(1).first ?? 255
                switch type {
                case 0:
                    let update = try await socket.read(3)
                    let count = Int(try RFBWire.uint16(update, at: 1))
                    guard count > 0, count <= 4096 else { throw AgentError.invalidAction }
                    var resized = false
                    for index in 0..<count {
                        let rect = try await socket.read(12)
                        switch try RFBWire.rectangleHeader(rect) {
                        case let .raw(x, y, w, h):
                            guard x+w <= image.width, y+h <= image.height else { throw AgentError.invalidAction }
                            let pixels = try await socket.read(w*h*4)
                            try image.apply(x: x, y: y, width: w, height: h, bgra: pixels)
                        case let .desktopSize(width, height):
                            // DesktopSize is the final rectangle and has no pixel payload.
                            guard index == count - 1, resizes < 8 else { throw AgentError.invalidAction }
                            try image.resize(width: width, height: height)
                            resizes += 1
                            resized = true
                        }
                    }
                    if resized {
                        // Discard the cropped boot-sized view: ask for the entire new desktop.
                        try await socket.send(RFBWire.updateRequest(width: UInt16(image.width), height: UInt16(image.height)))
                    } else {
                        receivedFrame = true
                    }
                case 2: break // bell
                case 3:
                    let cut = try await socket.read(7)
                    let length = Int(try RFBWire.uint32(cut, at: 3))
                    guard length <= 65_536 else { throw AgentError.invalidAction }
                    _ = try await socket.read(length) // never inject guest clipboard into iOS
                default: throw AgentError.unavailable("The local desktop sent an unsupported RFB message.")
                }
            }
            frame = image
            guard let provider = CGDataProvider(data: image.rgba as CFData),
                  let cg = CGImage(width: image.width, height: image.height, bitsPerComponent: 8, bitsPerPixel: 32,
                                   bytesPerRow: image.width*4, space: CGColorSpaceCreateDeviceRGB(),
                                   bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue),
                                   provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent),
                  let png = UIImage(cgImage: cg).pngData() else { throw AgentError.invalidAction }
            // Equal pixel bytes under a different geometry must invalidate an old approval.
            let revision = "\(image.width)x\(image.height):" + SHA256.hash(data: image.rgba).map { String(format: "%02x", $0) }.joined()
            return ComputerObservation(revision: revision, text: "Local Linux desktop, \(image.width)×\(image.height). Available tools: click, type, scroll, command, readFile, writeFile. Files are relative to /home/orbit. Commands run as user orbit in Linux.", screenshotPNG: png)
        } catch { disconnect(); throw error }
    }

    func execute(_ action: ToolAction) async throws -> ToolResult {
        guard !working else { throw AgentError.invalidTransition }
        working = true; defer { working = false }
        try action.validate()
        // The serial terminal/file bridge remains useful when the display is reconnecting.
        if action.kind == .command || action.kind == .readFile || action.kind == .writeFile {
            return try await guest.execute(action)
        }
        guard let image = frame, let socket = channel else { throw AgentError.unavailable("Observe the local desktop before sending input.") }
        do {
            switch action.kind {
            case .click, .scroll:
                let x = UInt16((action.x ?? 0) * Double(image.width-1)), y = UInt16((action.y ?? 0) * Double(image.height-1))
                let buttons: UInt8
                if action.kind == .click { buttons = 1 }
                else {
                    guard ["up", "down"].contains(action.value) else { throw AgentError.invalidAction }
                    buttons = action.value == "up" ? 8 : 16
                }
                try await socket.send(RFBWire.pointer(x: x, y: y, buttons: 0))
                // Conservative initial pacing matches the successful Linux guest
                // component test. Device/UTM interpreter timing is still unmeasured.
                try await Task.sleep(for: .seconds(1))
                try await socket.send(RFBWire.pointer(x: x, y: y, buttons: buttons))
                try await Task.sleep(for: .seconds(1))
                try await socket.send(RFBWire.pointer(x: x, y: y, buttons: 0))
            case .type:
                for scalar in action.value.unicodeScalars {
                    try Task.checkCancellation()
                    let symbol = RFBWire.keySymbol(scalar)
                    try await socket.send(RFBWire.key(symbol, down: true))
                    try await Task.sleep(for: .milliseconds(150))
                    try await socket.send(RFBWire.key(symbol, down: false))
                    try await Task.sleep(for: .milliseconds(150))
                }
            case .command, .readFile, .writeFile: throw AgentError.invalidTransition
            }
            try await Task.sleep(for: .seconds(3))
            return ToolResult(actionID: action.id, output: "Input dispatched. Observe again to verify.")
        } catch { disconnect(); throw error }
    }
    private func disconnect() { channel?.close(); channel = nil; frame = nil }
}

/// Fixed host and port prevent accidental substitution of a remote runtime.
final class LoopbackChannel: @unchecked Sendable {
    private let connection: NWConnection
    private let queue = DispatchQueue(label: "orbit.local-rfb")
    private var lineBuffer = Data() // owner serializes complete request/response exchanges
    init(port: UInt16) { connection = NWConnection(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port)!, using: .tcp) }
    func open() async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            let gate = OneShot(continuation)
            connection.stateUpdateHandler = { state in
                switch state {
                case .ready: gate.finish(.success(()))
                case .failed(let error): gate.finish(.failure(error))
                case .cancelled: gate.finish(.failure(CancellationError()))
                default: break
                }
            }
            connection.start(queue: queue)
            queue.asyncAfter(deadline: .now()+10) { [connection] in
                gate.finish(.failure(AgentError.unavailable("The local desktop connection timed out.")))
                // Do not cancel a successfully opened connection.
                if !gate.wasSuccessful { connection.cancel() }
            }
        }
    }
    func send(_ data: Data) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            let gate = OneShot(continuation)
            connection.send(content: data, completion: .contentProcessed { error in
                if let error { gate.finish(.failure(error)) } else { gate.finish(.success(())) }
            })
            queue.asyncAfter(deadline: .now()+10) { [connection] in
                if gate.finish(.failure(AgentError.unavailable("Desktop write timed out."))) { connection.cancel() }
            }
        }
    }
    func read(_ length: Int) async throws -> Data {
        guard length >= 0, length <= 16_777_216 else { throw AgentError.invalidAction }
        if length == 0 { return Data() }
        var bytes = Data()
        while bytes.count < length {
            try Task.checkCancellation()
            let remaining = length-bytes.count
            let part: Data = try await withCheckedThrowingContinuation { continuation in
                let gate = OneShot(continuation)
                connection.receive(minimumIncompleteLength: 1, maximumLength: remaining) { data, _, done, error in
                    if let error { gate.finish(.failure(error)) }
                    else if let data, !data.isEmpty { gate.finish(.success(data)) }
                    else { gate.finish(.failure(AgentError.unavailable(done ? "Desktop connection closed." : "Desktop returned no data."))) }
                }
                queue.asyncAfter(deadline: .now()+10) { [connection] in
                    if gate.finish(.failure(AgentError.unavailable("Desktop read timed out."))) { connection.cancel() }
                }
            }
            bytes.append(part)
        }
        return bytes
    }
    func readLine() async throws -> Data {
        while true {
            if let newline = lineBuffer.firstIndex(of: 10) {
                let result = Data(lineBuffer[..<newline])
                lineBuffer.removeSubrange(...newline)
                return result
            }
            guard lineBuffer.count < 262_144 else { throw AgentError.invalidAction }
            let data: Data = try await withCheckedThrowingContinuation { continuation in
                let gate = OneShot(continuation)
                connection.receive(minimumIncompleteLength: 1, maximumLength: 4096) { data, _, _, error in
                    if let error { gate.finish(.failure(error)) }
                    else if let data, !data.isEmpty { gate.finish(.success(data)) }
                    else { gate.finish(.failure(AgentError.unavailable("The local bridge closed its connection."))) }
                }
                queue.asyncAfter(deadline: .now()+35) { [connection] in
                    if gate.finish(.failure(AgentError.unavailable("The local bridge timed out."))) { connection.cancel() }
                }
            }
            lineBuffer.append(data)
        }
    }
    func close() { connection.cancel() }
    deinit { connection.cancel() }
}

private actor GuestAgentClient {
    let nonce: String
    init(nonce: String) { self.nonce = nonce }
    func ping() async throws -> Bool { try await request(kind: "ping", target: "", value: "") == "ready" }
    func execute(_ action: ToolAction) async throws -> ToolResult {
        let output = try await request(kind: action.kind.rawValue, target: action.target, value: action.value, requestID: action.id.uuidString)
        return ToolResult(actionID: action.id, output: output)
    }
    private func request(kind: String, target: String, value: String, requestID: String = UUID().uuidString) async throws -> String {
        let channel = LoopbackChannel(port: 5909)
        try await channel.open(); defer { channel.close() }
        let id = requestID
        let payload = try JSONSerialization.data(withJSONObject: ["id": id, "nonce": nonce, "kind": kind, "target": target, "value": value])
        try await channel.send(payload + Data([10]))
        // A virtio socket reconnect may expose a response queued by an earlier
        // timed-out request. Never attribute that response to this action.
        for _ in 0..<16 {
            let data = try await channel.readLine()
            if let output = try GuestReplyDecoder.output(data, nonce: nonce, requestID: id) { return output }
        }
        throw AgentError.unavailable("No matching local guest reply arrived. Inspect the action before retrying.")
    }
}

private final class OneShot<Value: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Value, Error>?
    private var success = false
    var wasSuccessful: Bool { lock.lock(); defer { lock.unlock() }; return success }
    init(_ continuation: CheckedContinuation<Value, Error>) { self.continuation = continuation }
    @discardableResult func finish(_ result: Result<Value, Error>) -> Bool {
        lock.lock()
        guard let continuation else { lock.unlock(); return false }
        self.continuation = nil
        if case .success = result { success = true }
        lock.unlock()
        continuation.resume(with: result)
        return true
    }
}
