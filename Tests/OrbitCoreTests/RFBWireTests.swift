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
}
