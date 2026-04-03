import Foundation

/// Core game logic for Moon or Doom.
///
/// Internally models 50x leveraged exposure so a -1% adverse price move
/// triggers a crash (50% loss). The UI never surfaces leverage or
/// any financial terminology -- only multiplier and payout.
final class GameEngine: @unchecked Sendable {
    private(set) var betAmount: Double
    let leverageFactor: Double

    private(set) var entryPrice: Double = 0
    private(set) var currentMultiplier: Double = 1.0
    private(set) var highWaterMark: Double = 1.0
    private var startTime: Date = .now

    struct TickResult {
        let multiplier: Double
        let payout: Double
        let riskLevel: RiskLevel
        let crashed: Bool
    }

    init(betAmount: Double, leverageFactor: Double = 50) {
        self.betAmount = betAmount
        self.leverageFactor = leverageFactor
    }

    func setEntryPrice(_ price: Double) {
        precondition(price > 0)
        entryPrice = price
        currentMultiplier = 1.0
        highWaterMark = 1.0
        startTime = .now
    }

    /// Recalculate weighted-average entry price after adding to the position.
    func addToPosition(additionalBet: Double, fillPrice: Double, newTotalSize: Double, oldSize: Double) {
        guard oldSize > 0, newTotalSize > 0 else { return }
        let addedSize = newTotalSize - oldSize
        entryPrice = (entryPrice * oldSize + fillPrice * addedSize) / newTotalSize
        betAmount += additionalBet
    }

    var elapsed: TimeInterval {
        Date.now.timeIntervalSince(startTime)
    }

    func processTick(_ price: Double) -> TickResult {
        guard entryPrice > 0 else {
            return TickResult(
                multiplier: 1.0,
                payout: betAmount,
                riskLevel: .safe,
                crashed: false
            )
        }

        let change = (price - entryPrice) / entryPrice
        let multiplier = max(0, 1.0 + change * leverageFactor)

        currentMultiplier = multiplier
        highWaterMark = max(highWaterMark, multiplier)

        let crashPriceThreshold = entryPrice * (1.0 - BulkConfig.crashThresholdPercent)
        let crashed = price <= crashPriceThreshold
        let payout = crashed ? (betAmount * multiplier) : betAmount * multiplier

        let riskLevel = Self.computeRisk(
            multiplier: multiplier,
            highWaterMark: highWaterMark
        )

        return TickResult(
            multiplier: multiplier,
            payout: payout,
            riskLevel: riskLevel,
            crashed: crashed
        )
    }

    /// Risk is based on drawdown from peak multiplier.
    /// - Within 5% of peak: safe
    /// - 5-20% drawdown: rising
    /// - >20% drawdown: critical
    private static func computeRisk(
        multiplier: Double,
        highWaterMark: Double
    ) -> RiskLevel {
        guard highWaterMark > 0 else { return .critical }
        let ratio = multiplier / highWaterMark
        if ratio > 0.95 { return .safe }
        if ratio > 0.80 { return .rising }
        return .critical
    }
}
