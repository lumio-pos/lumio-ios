import Foundation

extension LumioAPI {
    /// Signs in to the owner app. The API answers `E-110005` for a wrong email, a wrong password and a locked account
    /// alike.
    public func createAppSession(
        email: String, password: String
    ) async throws(APIFailure) -> AppTokens {
        try await post("auth/app/sign-in", AppSessionCreate(email: email, password: password))
    }
}

private struct AppSessionCreate: Encodable {
    let email: String
    let password: String
}

/// The tokens of a signed-in user of the owner app.
public struct AppTokens: Decodable, Equatable, Sendable {
    public let accessToken: String
    public let accessExpiresAt: Date
    public let refreshToken: String
    public let refreshExpiresAt: Date
}

/// `print`, `dump` and string interpolation read the mirror. It is empty, so that no token ends up in a log.
extension AppTokens: CustomReflectable {
    public var customMirror: Mirror { Mirror(self, children: [:], displayStyle: .struct) }
}
