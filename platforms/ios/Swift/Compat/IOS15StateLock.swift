import Foundation

// iOS 15 compatible state lock.
// Access to state is serialized through NSLock.

final class IOS15StateLock<State>: @unchecked Sendable {

    private let lock = NSLock()
    private var state: State

    init(initialState: State) {
        self.state = initialState
    }

    @discardableResult
    func withLock<Result>(
        _ body: (inout State) throws -> Result
    ) rethrows -> Result {

        lock.lock()
        defer { lock.unlock() }

        return try body(&state)
    }
}