import Foundation

/// A response may be queued across a local virtio socket reconnect. A different
/// request ID is stale, never evidence that the current action succeeded.
public enum GuestReplyDecoder {
    public static func output(_ data: Data, nonce: String, requestID: String) throws -> String? {
        guard data.count <= 262_144,
              let response = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              response["nonce"] as? String == nonce else {
            throw AgentError.unavailable("The local guest reply did not match this computer session.")
        }
        guard response["id"] as? String == requestID else { return nil }
        if let error = response["error"] as? String { throw AgentError.unavailable(error) }
        guard let output = response["output"] as? String, output.utf8.count <= 66_048 else { throw AgentError.invalidAction }
        return output
    }
}
