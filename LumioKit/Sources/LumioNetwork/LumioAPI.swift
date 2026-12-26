import Foundation

/// Calls the Lumio API for the user who is signed in. An app keeps one instance, because it holds the session.
public struct LumioAPI: Sendable {
    let transport: Transport
    let session: AppSession

    public init(storage: any TokenStorage) {
        self.init(baseURL: URL(string: "https://api.lumiopos.com")!, storage: storage)
    }

    init(
        baseURL: URL, storage: any TokenStorage, timeout: TimeInterval = 30,
        retryPause: Duration = .seconds(2), retryFor: Duration = .seconds(50)
    ) {
        let transport = Transport(baseURL: baseURL, timeout: timeout)
        self.transport = transport
        session = AppSession(
            storage: storage,
            refresh: TokenRefresh(transport: transport, pause: retryPause, retryFor: retryFor))
    }

    /// Starts with the state of now, and yields each change after it.
    public var sessionStates: AsyncStream<SessionState> {
        let (states, observer) = AsyncStream.makeStream(
            of: SessionState.self, bufferingPolicy: .bufferingNewest(1))
        Task { await session.add(observer) }
        return states
    }

    /// Reads as the user who is signed in. An expired access token is refreshed first.
    func get<Value: Decodable>(_ path: String) async throws(APIFailure) -> Value {
        let access = try await session.access()
        do {
            return try await transport.get(path, accessToken: access.tokens.accessToken)
        } catch {
            guard error.isRejected(with: .notSignedIn) else { throw error }
        }
        let renewed = try await session.renew(access)
        return try await transport.get(path, accessToken: renewed.tokens.accessToken)
    }
}
