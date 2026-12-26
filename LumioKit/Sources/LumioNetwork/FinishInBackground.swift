import Foundation
import os

/// Whether iOS still lets the app work.
final class BackgroundTime: Sendable {
    private let hasEnded = OSAllocatedUnfairLock(initialState: false)

    var isOver: Bool { hasEnded.withLock { $0 } }

    func end() { hasEnded.withLock { $0 = true } }
}

/// Starts work that iOS lets finish when the app goes to the background, for as long as iOS allows, about 30 seconds.
/// After that iOS stops the app at any moment.
@discardableResult
func finishInBackground<Value: Sendable>(
    _ reason: String, _ work: @escaping @Sendable (BackgroundTime) async -> Value
) -> Task<Value, Never> {
    let time = BackgroundTime()
    let isDone = DispatchSemaphore(value: 0)
    let (answer, answered) = AsyncStream.makeStream(of: Never.self)
    // iOS keeps the app running until this block returns. It calls it on a thread of its own, and a second time when the
    // time is over. When it gives no time at all, the first call says so.
    ProcessInfo.processInfo.performExpiringActivity(withReason: reason) { isExpired in
        if isExpired { time.end() }
        answered.finish()
        if isExpired { isDone.signal() } else { isDone.wait() }
    }
    return Task {
        for await _ in answer {}
        let value = await work(time)
        isDone.signal()
        return value
    }
}
