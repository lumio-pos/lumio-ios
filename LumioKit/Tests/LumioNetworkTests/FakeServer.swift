import Foundation
import Network

/// An HTTP server on the loopback address. It gives the replies in their order, one for each request.
actor FakeServer {
    enum Reply {
        case answer(status: Int, String)
        /// Sends the text as it is and closes the connection.
        case breakOff(String)
        case silence
    }

    enum Event {
        case request, disconnect
    }

    nonisolated var url: URL { URL(string: "http://127.0.0.1:\(listener.port!.rawValue)")! }
    /// The text of each request.
    private(set) var requests: [String] = []
    /// Yields when a request came in, and when a client closed its connection.
    nonisolated let events: AsyncStream<Event>

    private let listener: NWListener
    private let report: AsyncStream<Event>.Continuation
    private var replies: ArraySlice<Reply>

    init(_ replies: Reply...) async throws {
        self.replies = replies[...]
        (events, report) = AsyncStream.makeStream()
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: .any)
        listener = try NWListener(using: parameters)
        listener.newConnectionHandler = { [weak self] connection in
            Task { await self?.serve(connection) }
        }
        let (states, newState) = AsyncStream.makeStream(of: NWListener.State.self)
        listener.stateUpdateHandler = { newState.yield($0) }
        listener.start(queue: .global())
        for await state in states {
            if case .ready = state { break }
            if case .failed(let error) = state { throw error }
        }
    }

    deinit { listener.cancel() }

    private func serve(_ connection: NWConnection) async {
        connection.start(queue: .global())
        while let request = await connection.readRequest() {
            requests.append(request)
            report.yield(.request)
            switch replies.popFirst() {
            case .answer(let status, let body):
                await connection.write(
                    "HTTP/1.1 \(status) Status\r\nContent-Length: \(body.utf8.count)\r\n\r\n\(body)"
                )
            case .breakOff(let text):
                await connection.write(text)
                connection.cancel()
            case .silence, nil:
                break
            }
        }
        report.yield(.disconnect)
        connection.cancel()
    }
}

extension NWConnection {
    /// Returns nil when the client closed the connection.
    fileprivate func readRequest() async -> String? {
        var text = ""
        while true {
            if let head = text.range(of: "\r\n\r\n") {
                let length =
                    text[..<head.lowerBound]
                    .firstMatch(of: /(?i)content-length: (\d+)/).flatMap { Int($0.1) } ?? 0
                if text[head.upperBound...].utf8.count >= length { return text }
            }
            guard let data = await read() else { return nil }
            text += String(decoding: data, as: UTF8.self)
        }
    }

    private func read() async -> Data? {
        await withCheckedContinuation { continuation in
            receive(minimumIncompleteLength: 1, maximumLength: 65536) { data, _, _, _ in
                continuation.resume(returning: data)
            }
        }
    }

    fileprivate func write(_ text: String) async {
        await withCheckedContinuation { continuation in
            send(
                content: Data(text.utf8),
                completion: .contentProcessed { _ in continuation.resume() })
        }
    }
}
