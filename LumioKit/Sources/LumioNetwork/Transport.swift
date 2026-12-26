import Foundation

/// Sends one request to the API and reads its answer.
struct Transport: Sendable {
    private let baseURL: URL
    private let session: URLSession

    init(baseURL: URL, timeout: TimeInterval) {
        self.baseURL = baseURL
        // Ephemeral, so that no answer, and no token in it, is written to the disk.
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForResource = timeout
        session = URLSession(
            configuration: configuration, delegate: RedirectRefusal(), delegateQueue: nil)
    }

    func get<Value: Decodable>(
        _ path: String, accessToken: String
    ) async throws(APIFailure) -> Value {
        try await send(request("GET", path, accessToken: accessToken))
    }

    func post<Value: Decodable>(
        _ path: String, _ body: some Encodable
    ) async throws(APIFailure) -> Value {
        var request = request("POST", path)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        do {
            request.httpBody = try JSONEncoder().encode(body)
        } catch {
            throw Self.failure(for: error)
        }
        return try await send(request)
    }

    /// For a route that takes no body and returns no result.
    func post(_ path: String, accessToken: String) async throws(APIFailure) {
        let _: NoResult? = try await send(request("POST", path, accessToken: accessToken))
    }

    private func request(_ method: String, _ path: String, accessToken: String? = nil) -> URLRequest
    {
        var request = URLRequest(url: baseURL.appending(path: path))
        request.httpMethod = method
        if let accessToken {
            request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        }
        return request
    }

    private func send<Value: Decodable>(_ request: URLRequest) async throws(APIFailure) -> Value {
        let answer: Data
        let response: URLResponse
        do {
            (answer, response) = try await session.data(for: request)
        } catch {
            throw Self.failure(for: error)
        }
        return try Self.read(answer, status: (response as? HTTPURLResponse)?.statusCode ?? 0)
    }

    private static func failure(for error: any Error) -> APIFailure {
        if Task.isCancelled { return .cancelled }
        switch (error as? URLError)?.code {
        case .notConnectedToInternet, .cannotFindHost, .dnsLookupFailed, .cannotConnectToHost,
            .dataNotAllowed, .internationalRoamingOff, .callIsActive,
            // The login page of a public Wi-Fi answers in place of the API, and nothing was sent to it.
            .serverCertificateUntrusted, .serverCertificateHasUnknownRoot,
            .serverCertificateHasBadDate,
            .serverCertificateNotYetValid:
            return .noConnection
        default:
            return .noAnswer
        }
    }

    private static func read<Value: Decodable>(
        _ answer: Data, status: Int
    ) throws(APIFailure) -> Value {
        guard 200..<300 ~= status else {
            let refusal: ErrorBody = try decode(answer, status: status)
            throw .rejected(
                refusal.errors, retryAfter: refusal.meta.retryAfterSeconds.map { .seconds($0) })
        }
        let success: SuccessBody<Value> = try decode(answer, status: status)
        return success.result
    }

    private static func decode<Body: Decodable>(
        _ answer: Data, status: Int
    ) throws(APIFailure) -> Body {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            // Before iOS 26, the strategy .iso8601 refuses the milliseconds that the API sends.
            try Date(
                decoder.singleValueContainer().decode(String.self),
                strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true))
        }
        do {
            return try decoder.decode(Body.self, from: answer)
        } catch {
            throw .unreadable(status: status)
        }
    }
}

/// The contract has no redirect. Following one would send the password or the tokens to another address.
private final class RedirectRefusal: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession, task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest
    ) async -> URLRequest? {
        nil
    }
}

private struct NoResult: Decodable {}

private struct SuccessBody<Value: Decodable>: Decodable {
    let result: Value
}

private struct ErrorBody: Decodable {
    struct Meta: Decodable {
        let retryAfterSeconds: Int?
    }

    let errors: [APIError]
    let meta: Meta
}
