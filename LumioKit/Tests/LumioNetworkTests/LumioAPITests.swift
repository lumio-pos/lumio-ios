import Foundation
import Testing

@testable import LumioNetwork

@Suite(.timeLimit(.minutes(1)))
struct LumioAPITests {
    @Test
    func signInSendsTheCredentialsAndStoresTheTokens() async throws {
        let server = try await FakeServer(.answer(status: 200, tokens))

        let storage = FakeStorage()

        try await LumioAPI(baseURL: server.url, storage: storage)
            .createAppSession(email: "siti@warungsiti.example", password: "kopi-tubruk-pagi")

        let result = try #require(await storage.tokens)
        #expect(result.accessToken == "access")
        #expect(result.accessExpiresAt == Date(timeIntervalSince1970: 1_797_671_700))
        #expect(result.refreshToken == "refresh")
        #expect(result.refreshExpiresAt == Date(timeIntervalSince1970: 1_800_262_800))
        let request = try #require(await server.requests.first)
        #expect(request.hasPrefix("POST /auth/app/sign-in HTTP/1.1\r\n"))
        #expect(request.contains("Content-Type: application/json\r\n"))
        let body = try #require(request.components(separatedBy: "\r\n\r\n").last)
        #expect(
            try JSONDecoder().decode([String: String].self, from: Data(body.utf8))
                == ["email": "siti@warungsiti.example", "password": "kopi-tubruk-pagi"])
    }

    @Test
    func anAPIErrorIsRejectedWithItsCode() async throws {
        let body = """
            {"success":false,"message":"Wrong.","meta":{},"result":null,
             "errors":[{"code":"E-110005","field":"_root","message":"Wrong."}]}
            """
        #expect(
            try await failure(of: .answer(status: 401, body))
                == .rejected([APIError(code: "E-110005", field: "_root")], retryAfter: nil))
    }

    @Test
    func aRequestOverTheLimitSaysWhenToTryAgain() async throws {
        let body = """
            {"success":false,"message":"Too many.","meta":{"retryAfterSeconds":30},"result":null,
             "errors":[{"code":"E-100007","field":"_root","message":"Too many."}]}
            """
        #expect(
            try await failure(of: .answer(status: 429, body))
                == .rejected([APIError(code: "E-100007", field: "_root")], retryAfter: .seconds(30))
        )
    }

    @Test
    func anAnswerFromAProxyIsUnreadable() async throws {
        #expect(
            try await failure(of: .answer(status: 502, "<html></html>")) == .unreadable(status: 502)
        )
    }

    @Test(arguments: [
        #"{"result":{}}"#,
        tokens.replacingOccurrences(of: "2026-12-19T09:15:00.000Z", with: "soon"),
    ])
    func aSuccessWithoutThePromisedDataIsUnreadable(body: String) async throws {
        #expect(try await failure(of: .answer(status: 200, body)) == .unreadable(status: 200))
    }

    @Test(arguments: [303, 307])
    func aRedirectIsNotFollowed(status: Int) async throws {
        let other = try await FakeServer(.answer(status: 200, tokens))
        let redirect =
            "HTTP/1.1 \(status) Status\r\nLocation: \(other.url)\r\nContent-Length: 0\r\n\r\n"

        #expect(try await failure(of: .breakOff(redirect)) == .unreadable(status: status))

        #expect(await other.requests.isEmpty)
    }

    @Test
    func aClosedPortIsNoConnection() async throws {
        let url = try await FakeServer().url
        await #expect(throws: APIFailure.noConnection) {
            try await LumioAPI(baseURL: url, storage: FakeStorage()).createAppSession(
                email: "", password: "")
        }
    }

    @Test
    func aSilentServerIsNoAnswer() async throws {
        #expect(try await failure(of: .silence, timeout: 0.3) == .noAnswer)
    }

    @Test
    func anAnswerThatStopsHalfwayIsNoAnswer() async throws {
        let half = "HTTP/1.1 200 OK\r\nContent-Length: 500\r\n\r\n{"
        #expect(try await failure(of: .breakOff(half)) == .noAnswer)
    }

    @Test
    func aRequestIsNotSentAgainWhenTheConnectionDrops() async throws {
        let server = try await FakeServer(
            .answer(status: 200, tokens), .breakOff(""), .answer(status: 200, tokens))
        let api = LumioAPI(baseURL: server.url, storage: FakeStorage())

        try await api.createAppSession(email: "", password: "")
        await #expect(throws: APIFailure.noAnswer) {
            try await api.createAppSession(email: "", password: "")
        }

        #expect(await server.requests.count == 2)
    }

    @Test
    func aCancelledTaskCancelsItsRequest() async throws {
        let server = try await FakeServer(.silence)
        var events = server.events.makeAsyncIterator()
        let call = Task {
            try await LumioAPI(baseURL: server.url, storage: FakeStorage())
                .createAppSession(email: "", password: "")
        }
        #expect(await events.next() == .request)

        call.cancel()

        #expect(await events.next() == .disconnect)
        await #expect(throws: APIFailure.cancelled) { try await call.value }
    }

    @Test
    func noDescriptionShowsAToken() {
        let result = AppTokens(1)
        var dumped = ""
        dump(result, to: &dumped)

        for text in ["\(result)", String(reflecting: result), "\([result])", dumped] {
            #expect(text.contains("AppTokens"))
            #expect(!text.contains("access") && !text.contains("refresh"))
        }
    }

    /// The failure of a sign-in that the server gives this reply.
    private func failure(
        of reply: FakeServer.Reply, timeout: TimeInterval = 30
    ) async throws -> APIFailure? {
        let server = try await FakeServer(reply)
        return await #expect(throws: APIFailure.self) {
            try await LumioAPI(baseURL: server.url, storage: FakeStorage(), timeout: timeout)
                .createAppSession(email: "", password: "")
        }
    }
}

private let tokens = """
    {"success":true,"message":"OK.","meta":{},"errors":[],"added":"later","result":{
     "accessToken":"access","accessExpiresAt":"2026-12-19T09:15:00.000Z",
     "refreshToken":"refresh","refreshExpiresAt":"2027-01-18T09:00:00.000Z","added":"later"}}
    """
