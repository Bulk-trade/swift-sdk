import Foundation

/// Binary serializer matching the Bulk exchange's wincode format.
/// Used to produce the byte payload that gets Ed25519-signed.
///
/// Transaction layout:
///   [8 bytes] Actions count (u64 LE)
///   For each action:
///     [4 bytes] Discriminant (u32 LE) + action fields
///   [8 bytes] Nonce (u64 LE)
///   [32 bytes] Account pubkey
///   [32 bytes] Signer pubkey
public enum WincodeSerializer {

    // MARK: - Primitive writers

    public static func writeU32(_ value: UInt32) -> Data {
        var v = value.littleEndian
        return Data(bytes: &v, count: 4)
    }

    public static func writeU64(_ value: UInt64) -> Data {
        var v = value.littleEndian
        return Data(bytes: &v, count: 8)
    }

    public static func writeF64(_ value: Double) -> Data {
        var v = value.bitPattern.littleEndian
        return Data(bytes: &v, count: 8)
    }

    public static func writeBool(_ value: Bool) -> Data {
        Data([value ? 1 : 0])
    }

    public static func writeString(_ str: String) -> Data {
        let utf8 = Data(str.utf8)
        return writeU64(UInt64(utf8.count)) + utf8
    }

    public static func writePubkey(_ base58Key: String) -> Data {
        guard let bytes = Base58.decodeBytes(base58Key), bytes.count == 32 else {
            fatalError("Invalid pubkey: expected 32 bytes from base58, got \(base58Key)")
        }
        return Data(bytes)
    }

    // MARK: - Action discriminants (per API docs)

    private enum ActionDisc: UInt32 {
        case marketOrder = 0
        case limitOrder = 1
        case modifyOrder = 2
        case cancel = 3
        case cancelAll = 4
        case faucet = 7
        case agentWalletCreation = 8
        case updateUserSettings = 9
    }

    private enum TIFCode: UInt32 {
        case gtc = 0
        case ioc = 1
        case alo = 2
    }

    // MARK: - Action serializers (each produces the discriminant + fields)

    public static func serializeMarketOrder(
        symbol: String,
        isBuy: Bool,
        size: Double,
        reduceOnly: Bool
    ) -> Data {
        var d = Data()
        d += writeU32(ActionDisc.marketOrder.rawValue)
        d += writeString(symbol)
        d += writeBool(isBuy)
        d += writeF64(size)
        d += writeBool(reduceOnly)
        return d
    }

    public static func serializeLimitOrder(
        symbol: String,
        isBuy: Bool,
        price: Double,
        size: Double,
        tif: String,
        reduceOnly: Bool
    ) -> Data {
        let tifCode: UInt32
        switch tif.uppercased() {
        case "IOC": tifCode = TIFCode.ioc.rawValue
        case "ALO": tifCode = TIFCode.alo.rawValue
        default:    tifCode = TIFCode.gtc.rawValue
        }

        var d = Data()
        d += writeU32(ActionDisc.limitOrder.rawValue)
        d += writeString(symbol)
        d += writeBool(isBuy)
        d += writeF64(price)
        d += writeF64(size)
        d += writeU32(tifCode)
        d += writeBool(reduceOnly)
        return d
    }

    public static func serializeCancel(symbol: String, orderId: String) -> Data {
        var d = Data()
        d += writeU32(ActionDisc.cancel.rawValue)
        d += writeString(symbol)
        d += writePubkey(orderId)
        return d
    }

    public static func serializeCancelAll(symbols: [String]) -> Data {
        var d = Data()
        d += writeU32(ActionDisc.cancelAll.rawValue)
        d += writeU64(UInt64(symbols.count))
        for sym in symbols { d += writeString(sym) }
        return d
    }

    public static func serializeFaucet(user: String, amount: Double? = nil) -> Data {
        var d = Data()
        d += writeU32(ActionDisc.faucet.rawValue)
        d += writePubkey(user)
        if let amt = amount {
            d += writeBool(true)
            d += writeF64(amt)
        } else {
            d += writeBool(false)
        }
        return d
    }

    public static func serializeUpdateUserSettings(
        settings: [(symbol: String, leverage: Double)]
    ) -> Data {
        var d = Data()
        d += writeU32(ActionDisc.updateUserSettings.rawValue)
        d += writeU64(UInt64(settings.count))
        for (symbol, leverage) in settings {
            d += writeString(symbol)
            d += writeF64(leverage)
        }
        return d
    }

    public static func serializeAgentWallet(agentPubkey: String, isDelete: Bool) -> Data {
        var d = Data()
        d += writeU32(ActionDisc.agentWalletCreation.rawValue)
        d += writePubkey(agentPubkey)
        d += writeBool(isDelete)
        return d
    }

    // MARK: - Transaction envelope

    /// Wraps serialized action(s) into a full signable transaction.
    public static func serializeTransaction(
        actions: [Data],
        nonce: UInt64,
        account: String,
        signer: String
    ) -> Data {
        var d = Data()
        d += writeU64(UInt64(actions.count))
        for action in actions { d += action }
        d += writeU64(nonce)
        d += writePubkey(account)
        d += writePubkey(signer)
        return d
    }
}
