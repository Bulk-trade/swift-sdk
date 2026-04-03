import Foundation

/// HTTP client for Bulk exchange REST endpoints.
public enum BulkAPI {
    private static let baseURL = BulkConfig.httpBaseURL

    // MARK: - Public endpoints

    public struct ExchangeInfoEntry: Sendable {
        public let symbol: String
        public let lotSize: Double
        public let tickSize: Double
        public let minNotional: Double
        public let maxLeverage: Int

        public init(symbol: String, lotSize: Double, tickSize: Double, minNotional: Double, maxLeverage: Int) {
            self.symbol = symbol
            self.lotSize = lotSize
            self.tickSize = tickSize
            self.minNotional = minNotional
            self.maxLeverage = maxLeverage
        }
    }

    public static func getExchangeInfo() async throws -> [ExchangeInfoEntry] {
        let url = baseURL.appendingPathComponent("exchangeInfo")
        let (data, _) = try await URLSession.shared.data(from: url)
        guard let arr = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return []
        }
        return arr.compactMap { d in
            guard let sym = d["symbol"] as? String else { return nil }
            return ExchangeInfoEntry(
                symbol: sym,
                lotSize: d["lotSize"] as? Double ?? 0.001,
                tickSize: d["tickSize"] as? Double ?? 0.1,
                minNotional: d["minNotional"] as? Double ?? 10,
                maxLeverage: d["maxLeverage"] as? Int ?? 50
            )
        }
    }

    public static func getTicker(symbol: String) async throws -> WSTicker? {
        let url = baseURL.appendingPathComponent("ticker/\(symbol)")
        let (data, _) = try await URLSession.shared.data(from: url)
        guard let dict = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        return WSTicker(
            symbol: dict["symbol"] as? String ?? symbol,
            markPrice: dict["markPrice"] as? Double ?? 0,
            lastPrice: dict["lastPrice"] as? Double ?? 0,
            oraclePrice: dict["oraclePrice"] as? Double ?? 0,
            timestamp: 0,
            priceChangePercent: dict["priceChangePercent"] as? Double ?? 0,
            volume: dict["volume"] as? Double ?? 0,
            quoteVolume: dict["quoteVolume"] as? Double ?? 0
        )
    }

    // MARK: - Account

    public struct FullAccount: Sendable {
        public let positions: [FullAccountPosition]
        public let usdcBalance: Double
        public let availableBalance: Double

        public init(positions: [FullAccountPosition], usdcBalance: Double, availableBalance: Double) {
            self.positions = positions
            self.usdcBalance = usdcBalance
            self.availableBalance = availableBalance
        }
    }

    public struct FullAccountPosition: Sendable {
        public let coin: String
        public let size: Double
        public let price: Double

        public init(coin: String, size: Double, price: Double) {
            self.coin = coin
            self.size = size
            self.price = price
        }
    }

    public static func getFullAccount(pubkey: String) async throws -> FullAccount {
        let url = baseURL.appendingPathComponent("account")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = ["type": "fullAccount", "user": pubkey]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, _) = try await URLSession.shared.data(for: request)
        guard let arr = try JSONSerialization.jsonObject(with: data) as? [[String: Any]],
              let first = arr.first,
              let account = first["fullAccount"] as? [String: Any]
        else { return FullAccount(positions: [], usdcBalance: 0, availableBalance: 0) }

        let positionsRaw = account["positions"] as? [[String: Any]] ?? []
        let positions = positionsRaw.compactMap { p -> FullAccountPosition? in
            guard let coin = p["coin"] as? String ?? p["symbol"] as? String else { return nil }
            return FullAccountPosition(
                coin: coin,
                size: numericDouble(p["size"]),
                price: numericDouble(p["price"])
            )
        }

        var totalBalance = 0.0
        var availBalance = 0.0
        if let margin = account["margin"] as? [String: Any] {
            totalBalance = numericDouble(margin["totalBalance"])
            availBalance = numericDouble(margin["availableBalance"])
        }

        return FullAccount(positions: positions, usdcBalance: totalBalance, availableBalance: availBalance)
    }

    private static func numericDouble(_ value: Any?) -> Double {
        switch value {
        case let d as Double: return d
        case let n as NSNumber: return n.doubleValue
        case let s as String: return Double(s) ?? 0
        default: return 0
        }
    }

    // MARK: - Signed endpoints (all mutations go through POST /order)

    public static func postAction(payload: SignedTransaction) async throws {
        let url = baseURL.appendingPathComponent("order")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload.toHTTPBody())
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            let body = String(data: data, encoding: .utf8) ?? "no body"
            let code = (response as? HTTPURLResponse)?.statusCode ?? -1
            throw BulkAPIError.requestFailed(endpoint: "order", status: code, body: body)
        }
    }
}

public enum BulkAPIError: Error, LocalizedError, Sendable {
    case requestFailed(endpoint: String, status: Int, body: String)
    case accountNotFound

    public var errorDescription: String? {
        switch self {
        case .requestFailed(let ep, let status, let body):
            "API \(ep) failed (\(status)): \(body)"
        case .accountNotFound:
            "Account not found"
        }
    }
}
