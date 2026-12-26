import Foundation

public enum SessionState: Equatable, Sendable {
    case signedIn

    /// `endedByAPI` is true after the API ended the session, until the next sign-in or the next start of the app.
    case signedOut(endedByAPI: Bool)

    /// The device was not unlocked since its start, so it does not hand out its tokens. The next state follows as soon
    /// as it does.
    case unknown
}

/// Knows who is signed in. What it knows changes before the storage does, and the storage follows in the same order.
actor AppSession {
    /// The tokens of one sign-in. A request keeps the one it started with, so it never goes out as the next user.
    struct Access {
        fileprivate let signIn: UUID
        let tokens: AppTokens
    }

    typealias Refresh = Task<Result<AppTokens, APIFailure>, Never>
    /// Returns the error of the storage, if there was one.
    typealias Change = Task<TokenStorageError?, Never>

    struct SignIn {
        fileprivate let id = UUID()
        fileprivate(set) var tokens: AppTokens
        fileprivate(set) var refresh: Refresh?
    }

    private enum State {
        case unread
        case signedOut(endedByAPI: Bool)
        case signedIn(SignIn)

        var published: SessionState {
            switch self {
            case .unread: .unknown
            case .signedOut(let endedByAPI): .signedOut(endedByAPI: endedByAPI)
            case .signedIn: .signedIn
            }
        }
    }

    let refresh: TokenRefresh
    private let storage: any TokenStorage
    private var lastChange: Change?
    private var observers: [UUID: AsyncStream<SessionState>.Continuation] = [:]
    private var state = State.unread {
        didSet {
            guard state.published != oldValue.published else { return }
            for observer in observers.values { observer.yield(state.published) }
        }
    }

    private var current: SignIn? {
        if case .signedIn(let signIn) = state { signIn } else { nil }
    }

    init(storage: any TokenStorage, refresh: TokenRefresh) {
        self.storage = storage
        self.refresh = refresh
    }

    func add(_ observer: AsyncStream<SessionState>.Continuation) async {
        await readStorage()
        let id = UUID()
        observers[id] = observer
        observer.onTermination = { [weak self] _ in Task { await self?.removeObserver(id) } }
        if case .terminated = observer.yield(state.published) { removeObserver(id) }
        // Nothing tells the app that the device was unlocked.
        while case .unread = state, observers[id] != nil {
            try? await Task.sleep(for: .seconds(1))
            await readStorage()
        }
    }

    private func removeObserver(_ id: UUID) {
        observers[id] = nil
    }

    /// When the device cannot store the tokens, the user stays signed in until the app stops.
    func start(_ tokens: AppTokens) async {
        state = .signedIn(SignIn(tokens: tokens))
        _ = await store(tokens).value
    }

    /// Signs the user out here, and starts to remove the tokens from the device.
    func end() async -> (SignIn?, removal: Change) {
        await readStorage()
        let last = current
        state = .signedOut(endedByAPI: false)
        return (last, removal: store(nil))
    }

    /// Waits for a running refresh, because that ends the access token in use.
    func access() async throws(APIFailure) -> Access {
        await readStorage()
        if case .unread = state { throw .tokensUnavailable }
        guard let signIn = current else { throw .signedOut }
        guard let refresh = signIn.refresh else {
            return Access(signIn: signIn.id, tokens: signIn.tokens)
        }
        return try await result(of: refresh, for: signIn.id)
    }

    /// Returns new tokens in place of expired ones. Calls that wait for a running refresh take its result, a failure
    /// too: the API ends the session when it gets a refresh token a third time.
    func renew(_ expired: Access) async throws(APIFailure) -> Access {
        guard var signIn = current, signIn.id == expired.signIn else { throw .signedOut }
        guard signIn.tokens == expired.tokens else {
            return Access(signIn: signIn.id, tokens: signIn.tokens)
        }
        if let refresh = signIn.refresh { return try await result(of: refresh, for: signIn.id) }
        // Not in the task of the caller, because a closed screen must not lose tokens that the API has issued.
        let refresh = finishInBackground("Token refresh") {
            await self.replaceTokens(of: expired, within: $0)
        }
        signIn.refresh = refresh
        state = .signedIn(signIn)
        return try await result(of: refresh, for: signIn.id)
    }

    private func result(of refresh: Refresh, for signIn: UUID) async throws(APIFailure) -> Access {
        // `refresh.value` alone keeps a cancelled caller waiting until the refresh ends.
        let (results, answer) = AsyncStream.makeStream(of: Result<AppTokens, APIFailure>.self)
        Task { answer.yield(await refresh.value) }
        guard let result = await results.first(where: { _ in true }), !Task.isCancelled else {
            throw .cancelled
        }
        let tokens = try result.get()
        guard current?.id == signIn else { throw .signedOut }
        return Access(signIn: signIn, tokens: tokens)
    }

    /// After the end of the sign-in it changes nothing here, but the sign-out still needs the tokens.
    private func replaceTokens(
        of expired: Access, within time: BackgroundTime
    ) async -> Result<AppTokens, APIFailure> {
        do {
            let tokens = try await refresh(expired.tokens, within: time)
            if current?.id == expired.signIn {
                // Stored before they are used. When that fails, the user stays signed in until the app stops.
                _ = await store(tokens).value
            }
            // The user can have signed out meanwhile.
            if var signIn = current, signIn.id == expired.signIn {
                signIn.tokens = tokens
                signIn.refresh = nil
                state = .signedIn(signIn)
            }
            return .success(tokens)
        } catch {
            guard var signIn = current, signIn.id == expired.signIn else {
                return .failure(.signedOut)
            }
            guard error.isRejected(with: .refreshRefused) else {
                signIn.refresh = nil
                state = .signedIn(signIn)
                return .failure(error)
            }
            state = .signedOut(endedByAPI: true)
            // Tokens that stay on the device are refused again at the next start.
            _ = await store(nil).value
            return .failure(.signedOut)
        }
    }

    private func readStorage() async {
        guard case .unread = state else { return }
        let stored: AppTokens?
        do {
            stored = try await storage.read()
        } catch {
            guard !error.isLocked else { return }
            // Any other error can last, and a new sign-in is the way out of it.
            stored = nil
        }
        // Someone can have signed in meanwhile.
        guard case .unread = state else { return }
        state = stored.map { .signedIn(SignIn(tokens: $0)) } ?? .signedOut(endedByAPI: false)
    }

    /// Stores the tokens, or removes them when there are none. It runs after all earlier changes, also when the caller is
    /// cancelled.
    private func store(_ tokens: AppTokens?) -> Change {
        let change = Change { [storage, lastChange] in
            _ = await lastChange?.value
            do throws(TokenStorageError) {
                if let tokens { try await storage.save(tokens) } else { try await storage.clear() }
                return nil
            } catch {
                return error
            }
        }
        lastChange = change
        return change
    }
}
