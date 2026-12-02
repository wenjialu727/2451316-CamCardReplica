import Foundation

/// Abstracts UUID generation so tests can use deterministic identifiers.
public protocol Identifier: Sendable {
    func newID() -> UUID
}

public struct UUIDIdentifier: Identifier {
    public init() {}
    public func newID() -> UUID { UUID() }
}
