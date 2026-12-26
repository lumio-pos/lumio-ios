import Foundation

@testable import LumioNetwork

/// The part of the API that keeps sessions, with the rules of `refreshAppSession` in `openapi.json`: a refresh token
/// works once, and once more when the first answer got lost. The next use ends the session.
///
/// It starts with the session of `AppTokens(1)`. A sign-in starts the one of `AppTokens(10)`.
actor FakeSessions {
    enum Refresh {
        case answered
        /// The API carries it out, and the answer does not arrive.
        case lost
        /// The connection breaks before the API gets it.
        case dropped
        case refused, busy, badGateway, blockedByProxy
    }

    /// The requests in their order, for example `refresh-token refresh-1` and `sign-out access-2`.
    private(set) var requests: [String] = []
    /// The refresh token on the device at each successful read.
    private(set) var storedAtRead: [String?] = []

    private var server: FakeServer?
    private let storage: FakeStorage
    private var access: String?
    private var uses: [String: Int] = ["refresh-1": 0]
    private var newest = 1
    private var refreshes: ArraySlice<Refresh>
    private let losesConnectionAfterRead: Bool
    private var holdsRefreshes: Bool
    private var gates: [CheckedContinuation<Void, Never>] = []
    private var arrivals: [(prefix: String, CheckedContinuation<Void, Never>)] = []

    init(
        storage: FakeStorage, isExpired: Bool = true, refreshes: [Refresh] = [],
        losesConnectionAfterRead: Bool = false, holdsRefreshes: Bool = false
    ) {
        self.storage = storage
        access = isExpired ? nil : "access-1"
        self.refreshes = refreshes[...]
        self.losesConnectionAfterRead = losesConnectionAfterRead
        self.holdsRefreshes = holdsRefreshes
    }

    /// Starts the server, which runs as long as this object is there.
    func start() async throws -> URL {
        let server = try await FakeServer { [weak self] in await self?.reply(to: $0) ?? .silence }
        self.server = server
        return server.url
    }

    /// Answers the refreshes that were held.
    func release() {
        holdsRefreshes = false
        for gate in gates { gate.resume() }
        gates = []
    }

    /// Returns when a request of this kind has come in.
    func arrival(of prefix: String) async {
        if requests.contains(where: { $0.hasPrefix(prefix) }) { return }
        await withCheckedContinuation { arrivals.append((prefix, $0)) }
    }

    private func reply(to request: String) async -> FakeServer.Reply {
        let route = String(request.firstMatch(of: /^\w+ \/(?:auth\/)?(\S+)/)?.1 ?? "")
        let bearer = request.firstMatch(of: /Authorization: Bearer (\S+)/).map { String($0.1) }
        let refreshToken = request.firstMatch(of: /"refreshToken":"([^"]+)"/).map { String($0.1) }
        requests.append([route, bearer ?? refreshToken].compactMap { $0 }.joined(separator: " "))
        arrivals.removeAll { prefix, arrival in
            guard requests.contains(where: { $0.hasPrefix(prefix) }) else { return false }
            arrival.resume()
            return true
        }
        if holdsRefreshes, route == "refresh-token" {
            await withCheckedContinuation { gates.append($0) }
        }

        switch route {
        case "app/sign-in":
            return .answer(status: 200, issue(10))
        case "refresh-token":
            return refresh(refreshToken ?? "")
        case "sign-out":
            guard bearer == access, access != nil else { return refusal("E-110006") }
            access = nil
            uses = [:]
            return .answer(status: 200, #"{"result":null}"#)
        default:
            guard bearer == access, access != nil else {
                return losesConnectionAfterRead
                    ? .lastAnswer(status: 401, errorBody("E-110006")) : refusal("E-110006")
            }
            storedAtRead.append(await storage.tokens?.refreshToken)
            return .answer(status: 200, #"{"result":"\#(route)"}"#)
        }
    }

    private func refresh(_ token: String) -> FakeServer.Reply {
        let plan = refreshes.popFirst() ?? .answered
        switch plan {
        case .dropped: return .breakOff("")
        case .busy: return .answer(status: 503, errorBody("E-100004"))
        case .badGateway: return .answer(status: 502, "<html></html>")
        case .blockedByProxy: return .answer(status: 403, "<html></html>")
        case .refused: return refusal("E-110012")
        case .answered, .lost: break
        }
        guard let count = uses[token], count < 2 else {
            access = nil
            uses = [:]
            return refusal("E-110012")
        }
        uses[token] = count + 1
        let body = issue(newest + 1)
        return plan == .lost ? .breakOff("") : .answer(status: 200, body)
    }

    private func issue(_ number: Int) -> String {
        newest = number
        access = "access-\(number)"
        uses["refresh-\(number)"] = 0
        return """
            {"result":{"accessToken":"access-\(number)","accessExpiresAt":"2026-12-19T09:15:00.000Z",
             "refreshToken":"refresh-\(number)","refreshExpiresAt":"2027-01-18T09:00:00.000Z"}}
            """
    }

    private func refusal(_ code: String) -> FakeServer.Reply {
        .answer(status: 401, errorBody(code))
    }

    private func errorBody(_ code: String) -> String {
        #"{"errors":[{"code":"\#(code)","field":"_root","message":"No."}],"meta":{}}"#
    }
}
