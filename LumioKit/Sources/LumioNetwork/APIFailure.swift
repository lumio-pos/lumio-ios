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

    /// Nobody is signed in, or the session has ended.
    case signedOut

    /// The device was not unlocked since its start, so it did not hand out its tokens. The user is not signed out.
    case tokensUnavailable

    /// The task of the caller was cancelled. The API may have carried out the request.
    case cancelled
}

/// `field` is `_root` when no single field is at fault.
public struct APIError: Decodable, Equatable, Sendable {
    public let code: String
    public let field: String
}

extension APIFailure {
    enum Code: String {
        /// The access token has expired, or its session has ended.
        case notSignedIn = "E-110006"
        /// The refresh token has expired, was used too often, or its session has ended.
        case refreshRefused = "E-110012"
    }

    func isRejected(with code: Code) -> Bool {
        guard case .rejected(let errors, _) = self else { return false }
        return errors.contains { $0.code == code.rawValue }
    }
}
