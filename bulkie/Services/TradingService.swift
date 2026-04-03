import Foundation
import BulkSDK

/// High-level trading API. Game code calls openLong / closeLong and
/// never touches signing, WS, or serialization details.
actor TradingService {
    static let shared = TradingService()

    struct OpenResult: Sendable {
        let entryPrice: Double
        let size: Double
        let orderId: String
    }

    struct CloseResult: Sendable {
        let exitPrice: Double
        let size: Double
    }

    private var exchangeInfo: [String: BulkAPI.ExchangeInfoEntry] = [:]

    // MARK: - Exchange info cache

    func loadExchangeInfo() async {
        guard exchangeInfo.isEmpty else { return }
        if let entries = try? await BulkAPI.getExchangeInfo() {
            for e in entries { exchangeInfo[e.symbol] = e }
        }
    }

    func lotSize(for symbol: String) -> Double {
        exchangeInfo[symbol]?.lotSize ?? 0.001
    }

    // MARK: - Open position

    func openLong(symbol: String, betAmount: Double) async throws -> OpenResult {
        await loadExchangeInfo()

        guard let markPrice = await MarketDataStore.shared.latestMarkPrice(symbol: symbol),
              markPrice > 0
        else { throw TradingError.noPriceAvailable }

        let notional = betAmount * BulkConfig.gameLeverage
        let rawSize = notional / markPrice
        let lot = lotSize(for: symbol)
        let size = (rawSize / lot).rounded(.down) * lot

        guard size > 0 else { throw TradingError.sizeTooSmall }

        guard let wallet = await PrivyManager.shared.walletAddress else {
            throw TradingError.noWallet
        }

        let signed = try await SigningService.signMarketOrder(
            symbol: symbol,
            isBuy: true,
            size: size,
            reduceOnly: false,
            account: wallet,
            signer: wallet
        )

        let response = try await BulkOrderSocket.shared.postOrder(payload: signed)

        guard let fill = response.firstFill else {
            throw TradingError.orderRejected(response.firstError ?? "Unknown rejection")
        }

        return OpenResult(
            entryPrice: fill.avgPx,
            size: fill.totalSz,
            orderId: fill.oid
        )
    }

    // MARK: - Add to position

    func addToLong(symbol: String, betAmount: Double) async throws -> OpenResult {
        await loadExchangeInfo()

        guard let markPrice = await MarketDataStore.shared.latestMarkPrice(symbol: symbol),
              markPrice > 0
        else { throw TradingError.noPriceAvailable }

        let notional = betAmount * BulkConfig.gameLeverage
        let rawSize = notional / markPrice
        let lot = lotSize(for: symbol)
        let size = (rawSize / lot).rounded(.down) * lot

        guard size > 0 else { throw TradingError.sizeTooSmall }

        guard let wallet = await PrivyManager.shared.walletAddress else {
            throw TradingError.noWallet
        }

        let signed = try await SigningService.signMarketOrder(
            symbol: symbol,
            isBuy: true,
            size: size,
            reduceOnly: false,
            account: wallet,
            signer: wallet
        )

        let response = try await BulkOrderSocket.shared.postOrder(payload: signed)

        guard let fill = response.firstFill else {
            throw TradingError.orderRejected(response.firstError ?? "Unknown rejection")
        }

        return OpenResult(
            entryPrice: fill.avgPx,
            size: fill.totalSz,
            orderId: fill.oid
        )
    }

    // MARK: - Close position

    func closeLong(symbol: String, size: Double) async throws -> CloseResult {
        guard let wallet = await PrivyManager.shared.walletAddress else {
            throw TradingError.noWallet
        }

        let signed = try await SigningService.signMarketOrder(
            symbol: symbol,
            isBuy: false,
            size: size,
            reduceOnly: true,
            account: wallet,
            signer: wallet
        )

        let response = try await BulkOrderSocket.shared.postOrder(payload: signed)

        guard let fill = response.firstFill else {
            throw TradingError.closeRejected(response.firstError ?? "Unknown rejection")
        }

        return CloseResult(exitPrice: fill.avgPx, size: fill.totalSz)
    }

    /// Retry closing with exponential backoff -- position MUST be closed.
    func closeLongWithRetry(symbol: String, size: Double, maxAttempts: Int = 5) async throws -> CloseResult {
        var delay: UInt64 = 1_000_000_000
        for attempt in 0..<maxAttempts {
            do {
                return try await closeLong(symbol: symbol, size: size)
            } catch {
                if attempt == maxAttempts - 1 { throw error }
                try? await Task.sleep(nanoseconds: delay)
                delay = min(delay * 2, 8_000_000_000)
            }
        }
        throw TradingError.closeRejected("Exhausted retries")
    }
}

enum TradingError: Error, LocalizedError, Sendable {
    case noPriceAvailable
    case sizeTooSmall
    case noWallet
    case orderRejected(String)
    case closeRejected(String)

    var errorDescription: String? {
        switch self {
        case .noPriceAvailable: "No price data available. Please wait a moment and try again."
        case .sizeTooSmall: "Bet amount is too small for this market."
        case .noWallet: "Wallet not available. Please sign in again."
        case .orderRejected(let msg): "Order rejected: \(msg)"
        case .closeRejected(let msg): "Could not close position: \(msg)"
        }
    }
}
