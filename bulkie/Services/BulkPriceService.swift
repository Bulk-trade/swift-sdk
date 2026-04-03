import Foundation

/// Drop-in replacement for SimulatedPriceService that uses real market data
/// from the Bulk exchange WebSocket via MarketDataStore.
final class BulkPriceService: PriceServiceProtocol {
    func currentPrice(for market: MarketType) async -> Double {
        await MarketDataStore.shared.latestMarkPrice(symbol: market.internalSymbol) ?? 0
    }

    func priceStream(for market: MarketType) -> AsyncStream<PriceTick> {
        let symbol = market.internalSymbol
        return AsyncStream { continuation in
            let task = Task { @MainActor in
                let stream = MarketDataStore.shared.priceStream(for: symbol)
                for await tick in stream {
                    guard !Task.isCancelled else { break }
                    continuation.yield(tick)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
