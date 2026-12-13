import XCTest
@testable import OrbitCore

final class GuestReplyDecoderTests: XCTestCase {
    func testQueuedPingCannotMasqueradeAsCommandResult() throws {
        let stale = Data(#"{"id":"old-ping","nonce":"boot","output":"ready"}"#.utf8)
        let current = Data(#"{"id":"new-command","nonce":"boot","output":"exit=0\nLinux"}"#.utf8)
        XCTAssertNil(try GuestReplyDecoder.output(stale, nonce: "boot", requestID: "new-command"))
        XCTAssertEqual(try GuestReplyDecoder.output(current, nonce: "boot", requestID: "new-command"), "exit=0\nLinux")
    }
    func testOtherBootAndMatchingErrorFailClosed() {
        let otherBoot = Data(#"{"id":"action","nonce":"old-boot","output":"ok"}"#.utf8)
        let failure = Data(#"{"id":"action","nonce":"boot","error":"Permission denied"}"#.utf8)
        XCTAssertThrowsError(try GuestReplyDecoder.output(otherBoot, nonce: "boot", requestID: "action"))
        XCTAssertThrowsError(try GuestReplyDecoder.output(failure, nonce: "boot", requestID: "action"))
    }
}
