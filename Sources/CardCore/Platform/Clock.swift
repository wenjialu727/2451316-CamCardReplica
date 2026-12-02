import Foundation

/// Abstracts wall-clock time so view models and repositories can be tested
/// with fixed timestamps.
public protocol Clock: Sendable {
    func now() -> Date
}

public struct SystemClock: Clock {
    public init() {}
    public func now() -> Date { Date() }
}
