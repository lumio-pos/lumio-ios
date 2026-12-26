import Foundation

extension LumioAPI {
    /// Signs in to the owner app. The API answers `E-110005` for a wrong email, a wrong password and a locked account
    /// alike.
    public func createAppSession(email: String, password: String) async throws(APIFailure) {
        let tokens: AppTokens = try await transport.post(
            "auth/app/sign-in", AppSessionCreate(email: email, password: password))
        await session.start(tokens)
    }

    /// Signs out. The user is signed out at once, also without a connection. The end of the session at the API follows
    /// on its own. When it fails, the session there ends by itself after at most 30 days.
    ///
    /// After an error the tokens can still be on the device. A second call tries to remove them again.
    public func deleteSession() async throws(TokenStorageError) {
        let (last, removal) = await session.end()
        if let last {
            finishInBackground("Sign-out") { await endAtAPI(last, within: $0) }
        }
        if let error = await removal.value { throw error }
    }

    private func endAtAPI(_ last: AppSession.SignIn, within time: BackgroundTime) async {
        var tokens = last.tokens
        // A refresh that was running has ended the access token of before. When it failed, the old tokens can still work.
        if case .success(let renewed) = await last.refresh?.value { tokens = renewed }
        do {
            do {
                try await transport.post("auth/sign-out", accessToken: tokens.accessToken)
            } catch {
                guard error.isRejected(with: .notSignedIn) else { throw error }
                let renewed = try await session.refresh(tokens, within: time)
                try await transport.post("auth/sign-out", accessToken: renewed.accessToken)
            }
        } catch {
            // Nobody is signed in any more who could try again.
        }
    }
}

private struct AppSessionCreate: Encodable {
    let email: String
    let password: String
}

struct AppSessionRefresh: Encodable {
    let refreshToken: String
}

/// The tokens of a signed-in user of the owner app.
public struct AppTokens: Codable, Equatable, Sendable {
    public let accessToken: String
    public let accessExpiresAt: Date
    public let refreshToken: String
    public let refreshExpiresAt: Date
}

/// `print`, `dump` and string interpolation read the mirror. It is empty, so that no token ends up in a log.
extension AppTokens: CustomReflectable {
    public var customMirror: Mirror { Mirror(self, children: [:], displayStyle: .struct) }
}
