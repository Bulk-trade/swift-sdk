import Foundation
import BulkSDK

/// Composes WincodeSerializer + PrivyManager into high-level signing operations.
enum SigningService {

    // MARK: - Market order

    static func signMarketOrder(
        symbol: String,
        isBuy: Bool,
        size: Double,
        reduceOnly: Bool,
        account: String,
        signer: String
    ) async throws -> SignedTransaction {
        let nonce = currentNonce()

        let actionBin = WincodeSerializer.serializeMarketOrder(
            symbol: symbol, isBuy: isBuy, size: size, reduceOnly: reduceOnly
        )
        let txBytes = WincodeSerializer.serializeTransaction(
            actions: [actionBin], nonce: nonce, account: account, signer: signer
        )

        let sigBytes = try await PrivyManager.shared.signMessage(txBytes)
        let signature = Base58.encode(sigBytes)

        let actionJSON: [String: Any] = [
            "m": [
                "c": symbol,
                "b": isBuy,
                "sz": size,
                "r": reduceOnly,
            ] as [String: Any]
        ]

        return SignedTransaction(
            actions: [actionJSON],
            account: account,
            signer: signer,
            signature: signature,
            nonce: nonce
        )
    }

    // MARK: - Faucet

    static func signFaucetAction(user: String, amount: Double? = nil) async throws -> SignedTransaction {
        let nonce = currentNonce()

        let actionBin = WincodeSerializer.serializeFaucet(user: user, amount: amount)
        let txBytes = WincodeSerializer.serializeTransaction(
            actions: [actionBin], nonce: nonce, account: user, signer: user
        )

        let sigBytes = try await PrivyManager.shared.signMessage(txBytes)
        let signature = Base58.encode(sigBytes)

        var faucetBody: [String: Any] = ["u": user]
        if let amt = amount {
            faucetBody["amount"] = amt
        }
        let actionJSON: [String: Any] = ["faucet": faucetBody]

        return SignedTransaction(
            actions: [actionJSON],
            account: user,
            signer: user,
            signature: signature,
            nonce: nonce
        )
    }

    // MARK: - Helpers

    private static func currentNonce() -> UInt64 {
        UInt64(Date.now.timeIntervalSince1970 * 1000)
    }
}
