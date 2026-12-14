import Foundation

public enum RFBRectangle: Equatable, Sendable {
    case raw(x: Int, y: Int, width: Int, height: Int)
    case desktopSize(width: Int, height: Int)
}

/// RFB 3.8 raw pixels and DesktopSize. Independent of UIKit for protocol tests.
public enum RFBWire {
    public static let version = Data("RFB 003.008\n".utf8)
    // 32 bpp, 24 depth, little endian, true color, RGB shifts 16/8/0.
    public static let pixelFormat = Data([0,0,0,0, 32,24,0,1, 0,255,0,255,0,255, 16,8,0, 0,0,0])
    public static let rawEncoding = Data([2,0,0,1,0,0,0,0])
    // Raw(0), DesktopSize(-223). Linux changes display mode after the boot console.
    public static let supportedEncodings = Data([2,0,0,2, 0,0,0,0, 255,255,255,33])
    public static func rectangleHeader(_ data: Data) throws -> RFBRectangle {
        guard data.count == 12 else { throw AgentError.invalidAction }
        let x = Int(try uint16(data)), y = Int(try uint16(data, at: 2))
        let width = Int(try uint16(data, at: 4)), height = Int(try uint16(data, at: 6))
        guard (1...2048).contains(width), (1...2048).contains(height) else { throw AgentError.invalidAction }
        switch try uint32(data, at: 8) {
        case 0: return .raw(x: x, y: y, width: width, height: height)
        case 0xffff_ff21: return .desktopSize(width: width, height: height)
        default: throw AgentError.unavailable("The local desktop sent an unsupported encoding.")
        }
    }
    public static func updateRequest(width: UInt16, height: UInt16) -> Data {
        Data([3,0,0,0,0,0] + be(width) + be(height))
    }
    public static func pointer(x: UInt16, y: UInt16, buttons: UInt8) -> Data {
        Data([5,buttons] + be(x) + be(y))
    }
    public static func key(_ symbol: UInt32, down: Bool) -> Data {
        Data([4,down ? 1 : 0,0,0,UInt8((symbol >> 24) & 255),UInt8((symbol >> 16) & 255),UInt8((symbol >> 8) & 255),UInt8(symbol & 255)])
    }
    public static func keySymbol(_ scalar: Unicode.Scalar) -> UInt32 {
        switch scalar.value {
        case 10,13: 0xff0d
        case 9: 0xff09
        case 8: 0xff08
        case 0...255: scalar.value
        default: 0x01000000 | scalar.value
        }
    }
    public static func uint16(_ data: Data, at offset: Int = 0) throws -> UInt16 {
        guard offset >= 0, data.count >= offset + 2 else { throw AgentError.invalidAction }
        let b = Array(data)
        return UInt16(b[offset]) << 8 | UInt16(b[offset+1])
    }
    public static func uint32(_ data: Data, at offset: Int = 0) throws -> UInt32 {
        guard offset >= 0, data.count >= offset + 4 else { throw AgentError.invalidAction }
        let b = Array(data)
        return UInt32(b[offset]) << 24 | UInt32(b[offset+1]) << 16 | UInt32(b[offset+2]) << 8 | UInt32(b[offset+3])
    }
    private static func be(_ value: UInt16) -> [UInt8] { [UInt8(value >> 8), UInt8(value & 255)] }
}

public struct RawFramebuffer: Sendable {
    public let width: Int
    public let height: Int
    public private(set) var rgba: Data
    public init(width: Int, height: Int) throws {
        guard (1...2048).contains(width), (1...2048).contains(height) else { throw AgentError.invalidAction }
        self.width = width; self.height = height
        rgba = Data(repeating: 0, count: width * height * 4)
    }
    public mutating func resize(width: Int, height: Int) throws {
        var resized = try RawFramebuffer(width: width, height: height)
        let rowBytes = min(self.width, width) * 4
        // RFC6143 preserves the overlapping top-left pixels until the full refresh.
        for row in 0..<min(self.height, height) {
            let source = row * self.width * 4, destination = row * width * 4
            resized.rgba.replaceSubrange(destination..<destination + rowBytes, with: rgba[source..<source + rowBytes])
        }
        self = resized
    }
    public mutating func apply(x: Int, y: Int, width w: Int, height h: Int, bgra: Data) throws {
        guard x >= 0, y >= 0, w > 0, h > 0, x + w <= width, y + h <= height, bgra.count == w*h*4 else { throw AgentError.invalidAction }
        let input = Array(bgra)
        for row in 0..<h {
            for column in 0..<w {
                let source = (row*w+column)*4
                let dest = ((row+y)*width+column+x)*4
                rgba[dest] = input[source+2]; rgba[dest+1] = input[source+1]
                rgba[dest+2] = input[source]; rgba[dest+3] = 255
            }
        }
    }
}
