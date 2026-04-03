import Foundation

// MARK: - Protocol

protocol PriceServiceProtocol: Sendable {
    func currentPrice(for market: MarketType) async -> Double
    func priceStream(for market: MarketType) -> AsyncStream<PriceTick>
}

// MARK: - Simulated Price Service (Development)

/// Generates a biased random walk suitable for development and demo.
/// Prices drift upward with occasional sharp drops to trigger crashes.
final class SimulatedPriceService: PriceServiceProtocol {
    private let basePrices: [MarketType: Double] = [
        .solar: 180.0,
        .ether: 4460.0,
        .bit: 105_000.0,
    ]

    private let tickInterval: Duration = .milliseconds(200)

    func currentPrice(for market: MarketType) async -> Double {
        basePrices[market] ?? 100
    }

    func priceStream(for market: MarketType) -> AsyncStream<PriceTick> {
        let base = basePrices[market] ?? 100

        return AsyncStream { continuation in
            let task = Task.detached { [tickInterval] in
                var price = base
                let tickVolatility = base * 0.00015
                let upwardDrift = base * 0.00003

                while !Task.isCancelled {
                    try? await Task.sleep(for: tickInterval)

                    let noise = Self.gaussian() * tickVolatility
                    price += upwardDrift + noise

                    if Double.random(in: 0...1) < 0.008 {
                        let dropMagnitude = Double.random(in: 0.008...0.018)
                        price -= price * dropMagnitude
                    }

                    price = max(price * 0.5, price)

                    continuation.yield(PriceTick(price: price, timestamp: .now))
                }

                continuation.finish()
            }

            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// Box-Muller transform for Gaussian random numbers.
    private static func gaussian() -> Double {
        let u1 = Double.random(in: Double.ulpOfOne...1)
        let u2 = Double.random(in: 0...1)
        return sqrt(-2 * log(u1)) * cos(2 * .pi * u2)
    }
}

// MARK: - Live WebSocket Price Service (Production stub)

/// Connects to a real price feed over WebSocket.
/// Replace the URL and message parsing with your backend protocol.
final class LivePriceService: PriceServiceProtocol {
    private let baseURL: URL

    init(baseURL: URL) {
        self.baseURL = baseURL
    }

    func currentPrice(for market: MarketType) async -> Double {
        return 0
    }

    func priceStream(for market: MarketType) -> AsyncStream<PriceTick> {
        AsyncStream { continuation in
            let task = Task {
                let session = URLSession.shared
                let wsURL = baseURL.appendingPathComponent("ws/price/\(market.internalSymbol)")
                let wsTask = session.webSocketTask(with: wsURL)
                wsTask.resume()

                while !Task.isCancelled {
                    do {
                        let message = try await wsTask.receive()
                        if let tick = Self.parseTick(message) {
                            continuation.yield(tick)
                        }
                    } catch {
                        break
                    }
                }

                wsTask.cancel(with: .goingAway, reason: nil)
                continuation.finish()
            }

            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private static func parseTick(_ message: URLSessionWebSocketTask.Message) -> PriceTick? {
        guard case .string(let text) = message,
              let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let price = json["price"] as? Double
        else { return nil }
        return PriceTick(price: price, timestamp: .now)
    }
}
