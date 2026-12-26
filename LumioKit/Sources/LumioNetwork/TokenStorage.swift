import Foundation
import Security

/// Keeps the tokens on the device, so that the user is still signed in after a restart of the app.
public protocol TokenStorage: Sendable {
    /// Returns nil when no tokens are stored, or when what is stored cannot be read as tokens. After an error the tokens
    /// can still be there.
    func read() async throws(TokenStorageError) -> AppTokens?

    /// Replaces the stored tokens in one step. After an error the new ones are not stored, and the old ones can still be
    /// there.
    func save(_ tokens: AppTokens) async throws(TokenStorageError)

    /// After an error the tokens can still be there.
    func clear() async throws(TokenStorageError)
}

public struct TokenStorageError: Error, Equatable {
    /// What the Keychain answered. Nil when the failure was not in the Keychain.
    public let status: OSStatus?

    /// The device was not unlocked since its start.
    var isLocked: Bool { status == errSecInteractionNotAllowed }

    public init(status: OSStatus?) {
        self.status = status
    }
}
