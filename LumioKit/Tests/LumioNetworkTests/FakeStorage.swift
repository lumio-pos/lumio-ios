import Foundation

@testable import LumioNetwork

actor FakeStorage: TokenStorage {
    private(set) var tokens: AppTokens?
    /// While it is set, the storage refuses everything.
    private var error: TokenStorageError?

    init(_ tokens: AppTokens? = nil) {
        self.tokens = tokens
    }

    func fail(with error: TokenStorageError?) {
        self.error = error
    }

    func read() throws(TokenStorageError) -> AppTokens? {
        if let error { throw error }
        return tokens
    }

    func save(_ tokens: AppTokens) throws(TokenStorageError) {
        if let error { throw error }
        self.tokens = tokens
    }

    func clear() throws(TokenStorageError) {
        if let error { throw error }
        tokens = nil
    }
}

extension AppTokens {
    init(_ number: Int) {
        self.init(
            accessToken: "access-\(number)",
            accessExpiresAt: Date(timeIntervalSince1970: 1_797_671_700),
            refreshToken: "refresh-\(number)",
            refreshExpiresAt: Date(timeIntervalSince1970: 1_800_262_800))
    }
}
