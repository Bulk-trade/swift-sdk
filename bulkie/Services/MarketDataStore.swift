import Foundation

/// Caches latest ticker data from the Bulk WS and provides AsyncStreams
/// conforming to the existing PriceServiceProtocol pattern.
@MainActor
final class MarketDataStore: ObservableObject {
    static let shared = MarketDataStore()

    @Published private(set) var tickers: [String: WSTicker] = [:]

    private var priceContinuations: [String: [UUID: AsyncStream<PriceTick>.Continuation]] = [:]

    private init() {}

    func latestMarkPrice(symbol: String) -> Double? {
        tickers[symbol]?.markPrice
    }

    /// Returns an AsyncStream of PriceTick for a given symbol.
    /// Multiple consumers can listen concurrently.
    func priceStream(for symbol: String) -> AsyncStream<PriceTick> {
        let id = UUID()
        return AsyncStream { [weak self] continuation in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if self.priceContinuations[symbol] == nil {
                    self.priceContinuations[symbol] = [:]
                }
                self.priceContinuations[symbol]?[id] = continuation
            }
            continuation.onTermination = { [weak self] _ in
                Task { @MainActor in
                    self?.priceContinuations[symbol]?.removeValue(forKey: id)
                }
            }
        }
    }

    /// Start listening for ticker updates from BulkSocket.
    func startListening() {
        Task {
            await BulkSocket.shared.setTickerHandler { [weak self] ticker in
                Task { @MainActor [weak self] in
                    self?.handleTicker(ticker)
                }
            }
        }
    }

    func stopListening() {
        for (_, conts) in priceContinuations {
            for (_, cont) in conts { cont.finish() }
        }
        priceContinuations.removeAll()
    }

    private func handleTicker(_ ticker: WSTicker) {
        tickers[ticker.symbol] = ticker

        let tick = PriceTick(
            price: ticker.markPrice,
            timestamp: Date(timeIntervalSince1970: TimeInterval(ticker.timestamp) / 1000.0)
        )

        if let conts = priceContinuations[ticker.symbol] {
            for (_, cont) in conts {
                cont.yield(tick)
            }
        }
    }
}
