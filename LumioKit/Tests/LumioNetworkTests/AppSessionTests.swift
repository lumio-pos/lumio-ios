import Foundation
import Testing

@testable import LumioNetwork

@Suite(.timeLimit(.minutes(1)))
struct AppSessionTests {
    private let storage = FakeStorage(AppTokens(1))

    @Test
    func theUserIsSignedInWhenTheDeviceHasTokens() async throws {
        let (api, _) = try await start(FakeSessions(storage: storage))
        #expect(await state(of: api) == .signedIn)

        try await storage.clear()
        let (other, _) = try await start(FakeSessions(storage: storage))
        #expect(await state(of: other) == .signedOut(endedByAPI: false))
    }

    @Test
    func aCallWithAValidTokenRefreshesNothing() async throws {
        let (api, sessions) = try await start(FakeSessions(storage: storage, isExpired: false))

        #expect(try await read(api) == "tenant")

        #expect(await sessions.requests == ["tenant access-1"])
    }

    @Test
    func severalCallsWithAnExpiredTokenShareOneRefresh() async throws {
        let (api, sessions) = try await start(
            FakeSessions(storage: storage, holdsRefreshes: true))
        let calls = (1...5).map { _ in Task { try await read(api) } }
        await sessions.arrival(of: "refresh-token")
        await sessions.release()

        for call in calls { #expect(try await call.value == "tenant") }

        #expect(await refreshes(of: sessions) == ["refresh-token refresh-1"])
        #expect(await storage.tokens?.refreshToken == "refresh-2")
        #expect(await sessions.storedAtRead == Array(repeating: "refresh-2", count: 5))
    }

    @Test
    func callsThatWaitForARefreshShareItsFailureAndALaterCallTriesAgain() async throws {
        let (api, sessions) = try await start(
            FakeSessions(storage: storage, refreshes: [.busy], holdsRefreshes: true))
        let first = Task { try await read(api) }
        await sessions.arrival(of: "refresh-token")
        let others = (1...4).map { _ in Task { try await read(api) } }
        // Nothing shows from outside that a call waits.
        try await Task.sleep(for: .seconds(0.5))
        await sessions.release()

        for call in [first] + others {
            await #expect(throws: busy) { try await call.value }
        }
        #expect(await refreshes(of: sessions).count == 1)

        #expect(try await read(api) == "tenant")
        #expect(await state(of: api) == .signedIn)
    }

    @Test(arguments: [
        [FakeSessions.Refresh.lost], [.dropped], [.badGateway], [.dropped, .dropped, .dropped],
        [.lost, .busy], [.dropped, .badGateway],
    ])
    func aRefreshWhoseAnswerGotLostIsAskedAgain(refreshes: [FakeSessions.Refresh]) async throws {
        let (api, sessions) = try await start(FakeSessions(storage: storage, refreshes: refreshes))

        #expect(try await read(api) == "tenant")

        #expect(
            await self.refreshes(of: sessions)
                == Array(repeating: "refresh-token refresh-1", count: refreshes.count + 1))
        #expect(await state(of: api) == .signedIn)
    }

    @Test
    func aRefreshIsNotAskedAgainAfterItsTime() async throws {
        let (api, sessions) = try await start(
            FakeSessions(storage: storage, refreshes: [.lost]), retryFor: .milliseconds(5))

        await #expect(throws: APIFailure.noAnswer) { try await read(api) }

        #expect(await refreshes(of: sessions).count == 1)
        #expect(await state(of: api) == .signedIn)
    }

    @Test
    func aProxyThatRefusesTheRefreshIsNotAskedAgain() async throws {
        let (api, sessions) = try await start(
            FakeSessions(storage: storage, refreshes: [.blockedByProxy]))

        await #expect(throws: APIFailure.unreadable(status: 403)) { try await read(api) }

        #expect(await refreshes(of: sessions).count == 1)
        #expect(await state(of: api) == .signedIn)
    }

    @Test
    func aRefreshSendsNothingAfterTheBackgroundTime() async throws {
        let sessions = FakeSessions(storage: storage)
        let transport = Transport(baseURL: try await sessions.start(), timeout: 30)
        let refresh = TokenRefresh(
            transport: transport, pause: .milliseconds(10), retryFor: .seconds(30))
        let time = BackgroundTime()
        time.end()

        await #expect(throws: APIFailure.noConnection) {
            try await refresh(AppTokens(1), within: time)
        }

        #expect(await sessions.requests.isEmpty)
    }

    @Test(arguments: [[FakeSessions.Refresh.refused], [.dropped, .refused], [.lost, .lost]])
    func aRefusedRefreshSignsTheUserOut(refreshes: [FakeSessions.Refresh]) async throws {
        let (api, sessions) = try await start(FakeSessions(storage: storage, refreshes: refreshes))
        var states = api.sessionStates.makeAsyncIterator()
        #expect(await states.next() == .signedIn)

        await #expect(throws: APIFailure.signedOut) { try await read(api) }

        #expect(await states.next() == .signedOut(endedByAPI: true))
        #expect(await storage.tokens == nil)
        let count = await sessions.requests.count
        await #expect(throws: APIFailure.signedOut) { try await read(api) }
        #expect(await sessions.requests.count == count)

        try await api.createAppSession(email: "", password: "")
        #expect(await states.next() == .signedIn)
        #expect(try await read(api) == "tenant")
    }

    @Test
    func aLostConnectionKeepsTheSession() async throws {
        let (api, sessions) = try await start(
            FakeSessions(storage: storage, losesConnectionAfterRead: true))

        await #expect(throws: APIFailure.noConnection) { try await read(api) }

        #expect(await sessions.requests == ["tenant access-1"])
        #expect(await state(of: api) == .signedIn)
        #expect(await storage.tokens == AppTokens(1))
    }

    @Test
    func aCancelledCallerDoesNotCancelTheRefresh() async throws {
        let (api, sessions) = try await start(
            FakeSessions(storage: storage, holdsRefreshes: true))
        let call = Task { try await read(api) }
        await sessions.arrival(of: "refresh-token")

        call.cancel()
        await sessions.release()

        await #expect(throws: APIFailure.cancelled) { try await call.value }
        #expect(try await read(api) == "tenant")
        #expect(await storage.tokens?.refreshToken == "refresh-2")
        #expect(
            await sessions.requests
                == ["tenant access-1", "refresh-token refresh-1", "tenant access-2"])
    }

    /// The first call starts the refresh, and the second only waits for it.
    @Test(arguments: [0, 1])
    func aCancelledCallerStopsAtOnceAndTheOtherGetsTheNewTokens(cancelled: Int) async throws {
        let (api, sessions) = try await start(
            FakeSessions(storage: storage, holdsRefreshes: true))
        let first = Task { try await read(api) }
        await sessions.arrival(of: "refresh-token")
        let calls = [first, Task { try await read(api) }]
        // Nothing shows from outside that a call waits.
        try await Task.sleep(for: .seconds(0.5))

        calls[cancelled].cancel()

        // The refresh is still held, so a call that waits for it does not end here.
        await #expect(throws: APIFailure.cancelled) { try await calls[cancelled].value }
        await sessions.release()
        #expect(try await calls[1 - cancelled].value == "tenant")
        #expect(await refreshes(of: sessions) == ["refresh-token refresh-1"])
        #expect(await storage.tokens?.refreshToken == "refresh-2")
    }

    @Test
    func signOutClearsTheDeviceAndEndsTheSessionAtTheAPI() async throws {
        let (api, sessions) = try await start(FakeSessions(storage: storage, isExpired: false))

        try await api.deleteSession()

        #expect(await storage.tokens == nil)
        #expect(await state(of: api) == .signedOut(endedByAPI: false))
        await sessions.arrival(of: "sign-out access-1")
    }

    @Test
    func signOutWithAnExpiredTokenRefreshesFirst() async throws {
        let (api, sessions) = try await start(FakeSessions(storage: storage))

        try await api.deleteSession()

        await sessions.arrival(of: "sign-out access-2")
        #expect(
            await sessions.requests
                == ["sign-out access-1", "refresh-token refresh-1", "sign-out access-2"])
        #expect(await storage.tokens == nil)
        #expect(await state(of: api) == .signedOut(endedByAPI: false))
    }

    @Test
    func signOutWithoutAConnectionClearsTheDevice() async throws {
        let api = LumioAPI(baseURL: try await FakeServer().url, storage: storage)

        try await api.deleteSession()

        #expect(await storage.tokens == nil)
        #expect(await state(of: api) == .signedOut(endedByAPI: false))
    }

    @Test
    func aSignOutDuringARefreshStaysSignedOut() async throws {
        let (api, sessions) = try await start(
            FakeSessions(storage: storage, holdsRefreshes: true))
        let call = Task { try await read(api) }
        await sessions.arrival(of: "refresh-token")

        try await api.deleteSession()
        #expect(await storage.tokens == nil)
        await sessions.release()

        await #expect(throws: APIFailure.signedOut) { try await call.value }
        await sessions.arrival(of: "sign-out access-2")
        #expect(await refreshes(of: sessions).count == 1)
        #expect(await storage.tokens == nil)
        #expect(await state(of: api) == .signedOut(endedByAPI: false))
    }

    @Test
    func aSignOutDuringARefreshThatFailsStillEndsTheSessionAtTheAPI() async throws {
        let (api, sessions) = try await start(
            FakeSessions(storage: storage, refreshes: [.busy], holdsRefreshes: true))
        let call = Task { try await read(api) }
        await sessions.arrival(of: "refresh-token")

        try await api.deleteSession()
        await sessions.release()

        await #expect(throws: APIFailure.signedOut) { try await call.value }
        await sessions.arrival(of: "sign-out access-2")
        #expect(await storage.tokens == nil)
    }

    @Test
    func aRefreshOfTheLastUserLeavesTheNextOneSignedIn() async throws {
        let (api, sessions) = try await start(
            FakeSessions(storage: storage, refreshes: [.refused], holdsRefreshes: true))
        let call = Task { try await read(api) }
        await sessions.arrival(of: "refresh-token")
        try await api.deleteSession()
        try await api.createAppSession(email: "", password: "")

        await sessions.release()

        await #expect(throws: APIFailure.signedOut) { try await call.value }
        #expect(await storage.tokens == AppTokens(10))
        #expect(await state(of: api) == .signedIn)
        #expect(try await read(api) == "tenant")
    }

    @Test
    func aLockedDeviceIsNotASignOut() async throws {
        let (api, sessions) = try await start(FakeSessions(storage: storage, isExpired: false))
        await storage.fail(with: locked)
        var states = api.sessionStates.makeAsyncIterator()
        #expect(await states.next() == .unknown)
        await #expect(throws: APIFailure.tokensUnavailable) { try await read(api) }
        #expect(await sessions.requests.isEmpty)

        await storage.fail(with: nil)

        #expect(try await read(api) == "tenant")
        #expect(await states.next() == .signedIn)
    }

    @Test
    func aKeychainThatIsBrokenLetsTheUserSignInAgain() async throws {
        let (api, _) = try await start(FakeSessions(storage: storage))
        await storage.fail(with: TokenStorageError(status: errSecDecode))

        #expect(await state(of: api) == .signedOut(endedByAPI: false))
    }

    @Test
    func anObserverLearnsThatTheDeviceWasUnlocked() async throws {
        let (api, _) = try await start(FakeSessions(storage: storage))
        await storage.fail(with: locked)
        var states = api.sessionStates.makeAsyncIterator()
        #expect(await states.next() == .unknown)

        await storage.fail(with: nil)

        #expect(await states.next() == .signedIn)
    }

    @Test
    func theUserStaysSignedInWhenTheDeviceCannotStoreNewTokens() async throws {
        let (api, sessions) = try await start(FakeSessions(storage: storage))
        #expect(await state(of: api) == .signedIn)
        await storage.fail(with: locked)

        #expect(try await read(api) == "tenant")
        #expect(try await read(api) == "tenant")

        #expect(await refreshes(of: sessions).count == 1)
        #expect(await state(of: api) == .signedIn)
    }

    @Test
    func aSignOutThatCannotClearTheDeviceSaysSoAndCanBeRepeated() async throws {
        let (api, _) = try await start(FakeSessions(storage: storage, isExpired: false))
        #expect(await state(of: api) == .signedIn)
        await storage.fail(with: locked)

        await #expect(throws: locked) { try await api.deleteSession() }
        #expect(await state(of: api) == .signedOut(endedByAPI: false))

        await storage.fail(with: nil)
        try await api.deleteSession()
        #expect(await storage.tokens == nil)
    }

    private let busy = APIFailure.rejected(
        [APIError(code: "E-100004", field: "_root")], retryAfter: nil)
    private let locked = TokenStorageError(status: errSecInteractionNotAllowed)

    private func start(
        _ sessions: FakeSessions, retryFor: Duration = .seconds(30)
    ) async throws -> (LumioAPI, FakeSessions) {
        let api = LumioAPI(
            baseURL: try await sessions.start(), storage: storage, retryPause: .milliseconds(10),
            retryFor: retryFor
        )
        return (api, sessions)
    }

    private func read(_ api: LumioAPI) async throws(APIFailure) -> String {
        try await api.get("tenant")
    }

    private func state(of api: LumioAPI) async -> SessionState? {
        var states = api.sessionStates.makeAsyncIterator()
        return await states.next()
    }

    private func refreshes(of sessions: FakeSessions) async -> [String] {
        await sessions.requests.filter { $0.hasPrefix("refresh-token") }
    }
}
