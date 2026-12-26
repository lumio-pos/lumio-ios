/// Why a call to the API gave no result.
public enum APIFailure: Error, Equatable {
    /// The API refused the request. `retryAfter` is there when it says how long to wait before the next try.
    case rejected([APIError], retryAfter: Duration?)

    /// The device could not connect, so the API did not get the request.
    case noConnection

    /// No complete answer came back in time. The API may have carried out the request.
    case noAnswer

    /// The answer does not follow the contract. A proxy in front of the API can answer by itself, so only the status
    /// says what happened.
    case unreadable(status: Int)

    /// The task of the caller was cancelled. The API may have carried out the request.
    case cancelled
}

/// `field` is `_root` when no single field is at fault.
public struct APIError: Decodable, Equatable, Sendable {
    public let code: String
    public let field: String
}
