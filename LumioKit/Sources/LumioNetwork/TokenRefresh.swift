/// Trades a refresh token for new tokens.
struct TokenRefresh: Sendable {
    let transport: Transport
    let pause: Duration
    /// Shorter than the 60 seconds of the API, because a request needs time to arrive.
    let retryFor: Duration

    /// When an answer gets lost, the API may have spent the refresh token. It takes it once more within 60 seconds, and
    /// ends the session when it comes later. The next call would often be too late, so this asks again until that time
    /// is almost over.
    ///
    /// It sends nothing after the background time. iOS could stop the app before the answer, and the token would be spent.
    func callAsFunction(
        _ tokens: AppTokens, within time: BackgroundTime
    ) async throws(APIFailure) -> AppTokens {
        if time.isOver { throw .noConnection }
        // This clock goes on while iOS has the app suspended.
        let end = ContinuousClock.now + retryFor
        var mayBeSpent = false
        while true {
            do {
                return try await request(tokens)
            } catch {
                mayBeSpent = mayBeSpent || error.mayHaveSpentTheToken
                guard mayBeSpent, !error.isRejected(with: .refreshRefused) else { throw error }
                try? await Task.sleep(for: pause)
                guard ContinuousClock.now < end, !time.isOver else { throw error }
            }
        }
    }

    private func request(_ tokens: AppTokens) async throws(APIFailure) -> AppTokens {
        try await transport.post(
            "auth/refresh-token", AppSessionRefresh(refreshToken: tokens.refreshToken))
    }
}

extension APIFailure {
    fileprivate var mayHaveSpentTheToken: Bool {
        switch self {
        case .noAnswer: true
        // A proxy that redirects or refuses the request does not pass it on.
        case .unreadable(let status): !(300..<500 ~= status)
        default: false
        }
    }
}
