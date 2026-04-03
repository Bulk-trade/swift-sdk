import Foundation

/// Protocol for signing binary messages. The app provides a concrete
/// implementation backed by Privy's embedded wallet.
public protocol MessageSigner: Sendable {
    func sign(_ message: Data) async throws -> Data
}
