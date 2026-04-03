import Foundation

// MARK: - Configuration

public enum BulkConfig {
    private static func env(_ key: String) -> String {
        Bundle.main.infoDictionary?[key] as? String ?? ""
    }

    public static let httpBaseURL = URL(string: env("BULK_HTTP_BASE_URL"))!
    public static let wsURL = URL(string: env("BULK_WS_URL"))!
    public static let gameLeverage: Double = 50.0
    public static let crashThresholdPercent: Double = 0.01
    public static let allSymbols = ["BTC-USD", "ETH-USD", "SOL-USD"]
    public static let passkeyRelyingParty = env("BULK_PASSKEY_RP")
    public static let privyAppId = env("PRIVY_APP_ID")
    public static let privyClientId = env("PRIVY_CLIENT_ID")
}

// MARK: - WS Incoming: Ticker

public struct WSTicker: Sendable {
    public let symbol: String
    public let markPrice: Double
    public let lastPrice: Double
    public let oraclePrice: Double
    public let timestamp: Int64
    public let priceChangePercent: Double
    public let volume: Double
    public let quoteVolume: Double

    public init(symbol: String, markPrice: Double, lastPrice: Double, oraclePrice: Double, timestamp: Int64, priceChangePercent: Double, volume: Double, quoteVolume: Double) {
        self.symbol = symbol
        self.markPrice = markPrice
        self.lastPrice = lastPrice
        self.oraclePrice = oraclePrice
        self.timestamp = timestamp
        self.priceChangePercent = priceChangePercent
        self.volume = volume
        self.quoteVolume = quoteVolume
    }
}

// MARK: - WS Incoming: Account Snapshot

public struct WSMargin: Sendable {
    public let totalBalance: Double
    public let availableBalance: Double
    public let marginUsed: Double
    public let unrealizedPnl: Double

    public init(totalBalance: Double, availableBalance: Double, marginUsed: Double, unrealizedPnl: Double) {
        self.totalBalance = totalBalance
        self.availableBalance = availableBalance
        self.marginUsed = marginUsed
        self.unrealizedPnl = unrealizedPnl
    }
}

public struct WSPosition: Sendable {
    public let symbol: String
    public let size: Double
    public let price: Double
    public let fairPrice: Double
    public let unrealizedPnl: Double
    public let leverage: Double
    public let liquidationPrice: Double

    public init(symbol: String, size: Double, price: Double, fairPrice: Double, unrealizedPnl: Double, leverage: Double, liquidationPrice: Double) {
        self.symbol = symbol
        self.size = size
        self.price = price
        self.fairPrice = fairPrice
        self.unrealizedPnl = unrealizedPnl
        self.leverage = leverage
        self.liquidationPrice = liquidationPrice
    }
}

public struct WSAccountSnapshot: Sendable {
    public let margin: WSMargin
    public let positions: [WSPosition]

    public init(margin: WSMargin, positions: [WSPosition]) {
        self.margin = margin
        self.positions = positions
    }
}

// MARK: - WS Incoming: Account Deltas

public struct WSMarginUpdate: Sendable {
    public let totalBalance: Double
    public let availableBalance: Double
    public let marginUsed: Double
    public let unrealizedPnl: Double

    public init(totalBalance: Double, availableBalance: Double, marginUsed: Double, unrealizedPnl: Double) {
        self.totalBalance = totalBalance
        self.availableBalance = availableBalance
        self.marginUsed = marginUsed
        self.unrealizedPnl = unrealizedPnl
    }
}

public struct WSPositionUpdate: Sendable {
    public let symbol: String
    public let size: Double
    public let price: Double
    public let fairPrice: Double
    public let unrealizedPnl: Double

    public init(symbol: String, size: Double, price: Double, fairPrice: Double, unrealizedPnl: Double) {
        self.symbol = symbol
        self.size = size
        self.price = price
        self.fairPrice = fairPrice
        self.unrealizedPnl = unrealizedPnl
    }
}

public struct WSOrderUpdate: Sendable {
    public let status: String
    public let symbol: String
    public let orderId: String
    public let filledSize: Double
    public let vwap: Double
    public let isBuy: Bool
    public let reason: String?

    public var isTerminal: Bool {
        switch status {
        case "placed", "working": false
        default: true
        }
    }

    public init(status: String, symbol: String, orderId: String, filledSize: Double, vwap: Double, isBuy: Bool, reason: String?) {
        self.status = status
        self.symbol = symbol
        self.orderId = orderId
        self.filledSize = filledSize
        self.vwap = vwap
        self.isBuy = isBuy
        self.reason = reason
    }
}

public struct WSFill: Sendable {
    public let symbol: String
    public let orderId: String
    public let price: Double
    public let size: Double
    public let isBuy: Bool

    public init(symbol: String, orderId: String, price: Double, size: Double, isBuy: Bool) {
        self.symbol = symbol
        self.orderId = orderId
        self.price = price
        self.size = size
        self.isBuy = isBuy
    }
}

// MARK: - WS Incoming: Post Response

public struct WSOrderStatus: Sendable {
    public enum Kind: Sendable {
        case resting(oid: String)
        case filled(oid: String, totalSz: Double, avgPx: Double)
        case partiallyFilled(oid: String, totalSz: Double, avgPx: Double)
        case error(message: String)
        case cancelled(oid: String)
        case other(status: String, oid: String?)
    }

    public let kind: Kind

    public init(kind: Kind) {
        self.kind = kind
    }
}

public struct WSPostResponse: Sendable {
    public let id: Int
    public let statuses: [WSOrderStatus]

    public init(id: Int, statuses: [WSOrderStatus]) {
        self.id = id
        self.statuses = statuses
    }

    public var firstFill: (oid: String, totalSz: Double, avgPx: Double)? {
        for s in statuses {
            switch s.kind {
            case .filled(let oid, let sz, let px): return (oid, sz, px)
            case .partiallyFilled(let oid, let sz, let px): return (oid, sz, px)
            default: continue
            }
        }
        return nil
    }

    public var firstError: String? {
        for s in statuses {
            if case .error(let msg) = s.kind { return msg }
        }
        return nil
    }
}

// MARK: - Account message envelope

public enum WSAccountMessage: Sendable {
    case snapshot(WSAccountSnapshot)
    case marginUpdate(WSMarginUpdate)
    case positionUpdate(WSPositionUpdate)
    case orderUpdate(WSOrderUpdate)
    case fill(WSFill)
}

// MARK: - Signed transaction (for sending to WS/HTTP)

public struct SignedTransaction: @unchecked Sendable {
    public let actions: [[String: Any]]
    public let account: String
    public let signer: String
    public let signature: String
    public let nonce: UInt64

    public init(actions: [[String: Any]], account: String, signer: String, signature: String, nonce: UInt64) {
        self.actions = actions
        self.account = account
        self.signer = signer
        self.signature = signature
        self.nonce = nonce
    }

    public func toWSPayload(id: Int) -> [String: Any] {
        [
            "method": "post",
            "request": [
                "type": "action",
                "payload": transactionBody,
            ] as [String: Any],
            "id": id,
        ]
    }

    public func toHTTPBody() -> [String: Any] {
        transactionBody
    }

    private var transactionBody: [String: Any] {
        [
            "actions": actions,
            "nonce": nonce,
            "account": account,
            "signer": signer,
            "signature": signature,
        ]
    }
}

// MARK: - JSON Parsing Helpers

public enum BulkJSONParser {
    public static func parseTicker(_ data: [String: Any]) -> WSTicker? {
        guard let ticker = data["ticker"] as? [String: Any],
              let symbol = ticker["symbol"] as? String,
              let mark = ticker["markPrice"] as? Double,
              let last = ticker["lastPrice"] as? Double
        else { return nil }
        return WSTicker(
            symbol: symbol,
            markPrice: mark,
            lastPrice: last,
            oraclePrice: ticker["oraclePrice"] as? Double ?? mark,
            timestamp: ticker["timestamp"] as? Int64 ?? 0,
            priceChangePercent: ticker["priceChangePercent"] as? Double ?? 0,
            volume: ticker["volume"] as? Double ?? 0,
            quoteVolume: ticker["quoteVolume"] as? Double ?? 0
        )
    }

    public static func parseAccountMessage(_ data: [String: Any]) -> WSAccountMessage? {
        guard let type = data["type"] as? String else { return nil }

        switch type {
        case "accountSnapshot":
            return parseAccountSnapshot(data).map { .snapshot($0) }
        case "marginUpdate":
            return parseMarginUpdate(data).map { .marginUpdate($0) }
        case "positionUpdate":
            return parsePositionUpdate(data).map { .positionUpdate($0) }
        case "orderUpdate":
            return parseOrderUpdate(data).map { .orderUpdate($0) }
        case "fill":
            return parseFill(data).map { .fill($0) }
        default:
            return nil
        }
    }

    public static func parseAccountSnapshot(_ d: [String: Any]) -> WSAccountSnapshot? {
        guard let m = d["margin"] as? [String: Any] else { return nil }
        let margin = WSMargin(
            totalBalance: m["totalBalance"] as? Double ?? 0,
            availableBalance: m["availableBalance"] as? Double ?? 0,
            marginUsed: m["marginUsed"] as? Double ?? 0,
            unrealizedPnl: m["unrealizedPnl"] as? Double ?? 0
        )
        let positionsRaw = d["positions"] as? [[String: Any]] ?? []
        let positions = positionsRaw.compactMap { p -> WSPosition? in
            guard let sym = p["symbol"] as? String else { return nil }
            return WSPosition(
                symbol: sym,
                size: p["size"] as? Double ?? 0,
                price: p["price"] as? Double ?? 0,
                fairPrice: p["fairPrice"] as? Double ?? 0,
                unrealizedPnl: p["unrealizedPnl"] as? Double ?? 0,
                leverage: p["leverage"] as? Double ?? 0,
                liquidationPrice: p["liquidationPrice"] as? Double ?? 0
            )
        }
        return WSAccountSnapshot(margin: margin, positions: positions)
    }

    public static func parseMarginUpdate(_ d: [String: Any]) -> WSMarginUpdate? {
        WSMarginUpdate(
            totalBalance: d["totalBalance"] as? Double ?? 0,
            availableBalance: d["availableBalance"] as? Double ?? 0,
            marginUsed: d["marginUsed"] as? Double ?? 0,
            unrealizedPnl: d["unrealizedPnl"] as? Double ?? 0
        )
    }

    public static func parsePositionUpdate(_ d: [String: Any]) -> WSPositionUpdate? {
        guard let sym = d["symbol"] as? String else { return nil }
        return WSPositionUpdate(
            symbol: sym,
            size: d["size"] as? Double ?? 0,
            price: d["price"] as? Double ?? 0,
            fairPrice: d["fairPrice"] as? Double ?? 0,
            unrealizedPnl: d["unrealizedPnl"] as? Double ?? 0
        )
    }

    public static func parseOrderUpdate(_ d: [String: Any]) -> WSOrderUpdate? {
        guard let status = d["status"] as? String,
              let symbol = d["symbol"] as? String
        else { return nil }
        return WSOrderUpdate(
            status: status,
            symbol: symbol,
            orderId: d["orderId"] as? String ?? "",
            filledSize: d["filledSize"] as? Double ?? 0,
            vwap: d["vwap"] as? Double ?? 0,
            isBuy: d["isBuy"] as? Bool ?? true,
            reason: d["reason"] as? String
        )
    }

    public static func parseFill(_ d: [String: Any]) -> WSFill? {
        guard let sym = d["symbol"] as? String else { return nil }
        return WSFill(
            symbol: sym,
            orderId: d["orderId"] as? String ?? "",
            price: d["price"] as? Double ?? 0,
            size: d["size"] as? Double ?? 0,
            isBuy: d["isBuy"] as? Bool ?? true
        )
    }

    public static func parsePostResponse(id: Int, data: [String: Any]) -> WSPostResponse? {
        guard let payload = data["payload"] as? [String: Any],
              let response = payload["response"] as? [String: Any],
              let orderData = response["data"] as? [String: Any],
              let statusesRaw = orderData["statuses"] as? [[String: Any]]
        else { return nil }

        let statuses = statusesRaw.map { parseOrderStatus($0) }
        return WSPostResponse(id: id, statuses: statuses)
    }

    private static func parseOrderStatus(_ dict: [String: Any]) -> WSOrderStatus {
        if let filled = dict["filled"] as? [String: Any] {
            return WSOrderStatus(kind: .filled(
                oid: filled["oid"] as? String ?? "",
                totalSz: filled["totalSz"] as? Double ?? 0,
                avgPx: filled["avgPx"] as? Double ?? 0
            ))
        }
        if let pf = dict["partiallyfilled"] as? [String: Any] ?? dict["partiallyFilled"] as? [String: Any] {
            return WSOrderStatus(kind: .partiallyFilled(
                oid: pf["oid"] as? String ?? "",
                totalSz: pf["totalSz"] as? Double ?? 0,
                avgPx: pf["avgPx"] as? Double ?? 0
            ))
        }
        if let resting = dict["resting"] as? [String: Any] {
            return WSOrderStatus(kind: .resting(oid: resting["oid"] as? String ?? ""))
        }
        if let err = dict["error"] as? [String: Any] {
            return WSOrderStatus(kind: .error(message: err["message"] as? String ?? "Unknown error"))
        }
        if let cancelled = dict["cancelled"] as? [String: Any] {
            return WSOrderStatus(kind: .cancelled(oid: cancelled["oid"] as? String ?? ""))
        }
        let statusKey = dict.keys.first ?? "unknown"
        let inner = dict[statusKey] as? [String: Any]
        return WSOrderStatus(kind: .other(status: statusKey, oid: inner?["oid"] as? String))
    }
}
