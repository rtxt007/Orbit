import XCTest
@testable import OrbitCore

final class RFBWireTests: XCTestCase {
    func testPointerAndUnicodeEncoding() {
        XCTAssertEqual(Array(RFBWire.pointer(x: 258, y: 772, buttons: 1)), [5,1,1,2,3,4])
        XCTAssertEqual(RFBWire.keySymbol("é".unicodeScalars.first!), 233)
        XCTAssertEqual(RFBWire.keySymbol("界".unicodeScalars.first!), 0x0100754c)
        XCTAssertEqual(RFBWire.keySymbol("\n".unicodeScalars.first!), 0xff0d)
    }
    func testRawRectanglesConvertBGRAndKeepOtherPixels() throws {
        var frame = try RawFramebuffer(width: 2, height: 2)
        try frame.apply(x: 1, y: 0, width: 1, height: 1, bgra: Data([10,20,30,0]))
        XCTAssertEqual(Array(frame.rgba[4..<8]), [30,20,10,255])
        XCTAssertEqual(Array(frame.rgba[0..<4]), [0,0,0,0])
        XCTAssertThrowsError(try frame.apply(x: 2, y: 0, width: 1, height: 1, bgra: Data([0,0,0,0])))
        XCTAssertThrowsError(try RawFramebuffer(width: 65_535, height: 65_535))
    }
    func testTruncatedPacketRejected() {
        XCTAssertThrowsError(try RFBWire.uint16(Data([1])))
        XCTAssertThrowsError(try RFBWire.uint32(Data([1,2,3])))
    }
    func testBootConsoleExpandsToDesktopWithoutClippingNewPixels() throws {
        var frame = try RawFramebuffer(width: 720, height: 400)
        try frame.apply(x: 10, y: 20, width: 1, height: 1, bgra: Data([1,2,3,0]))
        let resize = try RFBWire.rectangleHeader(Data([0,0,0,0,5,0,3,32,255,255,255,33]))
        XCTAssertEqual(resize, .desktopSize(width: 1280, height: 800))
        try frame.resize(width: 1280, height: 800)
        let retained = (20 * 1280 + 10) * 4
        XCTAssertEqual(Array(frame.rgba[retained..<retained+4]), [3,2,1,255])
        try frame.apply(x: 1279, y: 799, width: 1, height: 1, bgra: Data([4,5,6,0]))
        XCTAssertEqual(Array(frame.rgba.suffix(4)), [6,5,4,255])
        XCTAssertEqual(frame.rgba.count, 1280 * 800 * 4)
        try frame.resize(width: 640, height: 480)
        let shrunk = (20 * 640 + 10) * 4
        XCTAssertEqual(Array(frame.rgba[shrunk..<shrunk+4]), [3,2,1,255])
        XCTAssertEqual(frame.rgba.count, 640 * 480 * 4)
    }
    func testResizeNegotiationAndIgnoredPseudoRectanglePosition() throws {
        XCTAssertEqual(try RFBWire.uint16(RFBWire.supportedEncodings, at: 2), 2)
        XCTAssertEqual(try RFBWire.uint32(RFBWire.supportedEncodings, at: 4), 0)
        XCTAssertEqual(try RFBWire.uint32(RFBWire.supportedEncodings, at: 8), UInt32(bitPattern: -223))
        XCTAssertEqual(try RFBWire.rectangleHeader(Data([0,7,0,9,2,128,1,224,255,255,255,33])),
                       .desktopSize(width: 640, height: 480))
    }
    func testInvalidResizeRejectedWithoutReplacingExistingFramebuffer() throws {
        var frame = try RawFramebuffer(width: 2, height: 2)
        XCTAssertThrowsError(try frame.resize(width: 0, height: 800))
        XCTAssertThrowsError(try frame.resize(width: 65_535, height: 65_535))
        XCTAssertEqual(frame.width, 2)
        XCTAssertEqual(frame.rgba.count, 16)
        XCTAssertThrowsError(try RFBWire.rectangleHeader(Data([0,0,0,0,255,255,255,255,255,255,255,33])))
        XCTAssertThrowsError(try RFBWire.rectangleHeader(Data([0,0,0,0,0,1,0,1,255,255,255,32])))
        XCTAssertThrowsError(try RFBWire.rectangleHeader(Data(repeating: 0, count: 11)))
    }
}
