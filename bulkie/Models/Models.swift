import Foundation

// MARK: - Market Types

enum MarketType: String, CaseIterable, Identifiable, Hashable {
    case bit
    case ether
    case solar

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .solar: "SOL-USD"
        case .ether: "ETH-USD"
        case .bit: "BTC-USD"
        }
    }

    var shortName: String {
        switch self {
        case .solar: "SOL"
        case .ether: "ETH"
        case .bit: "BTC"
        }
    }

    var internalSymbol: String { displayName }

    var referenceValue: String {
        switch self {
        case .solar: "180"
        case .ether: "4,460"
        case .bit: "105,000"
        }
    }
}

// MARK: - Run Status

enum RunStatus: Equatable {
    case idle
    case launching
    case live
    case ejected(multiplier: Double)
    case crashed(multiplier: Double)

    var isTerminal: Bool {
        switch self {
        case .ejected, .crashed: true
        default: false
        }
    }

    var isActive: Bool {
        switch self {
        case .launching, .live: true
        default: false
        }
    }
}

// MARK: - Risk Level

enum RiskLevel: Hashable {
    case safe
    case rising
    case critical
}

// MARK: - Run Configuration

struct RunConfig: Hashable {
    var betAmount: Double = 100
    var marketType: MarketType = .bit
    var autoCashOutEnabled: Bool = false
    var autoCashOutMultiplier: Double = 2.5

    static let betPresets: [Double] = [50, 100, 500]
    static let autoCashOutRange: ClosedRange<Double> = 1.2...10.0
}

// MARK: - Run Result

struct RunResult: Hashable {
    let id: UUID
    let config: RunConfig
    let finalMultiplier: Double
    let payout: Double
    let didEject: Bool
    let duration: TimeInterval

    var profit: Double { payout - config.betAmount }
    var isWin: Bool { didEject && profit >= 0 }

    var formattedMultiplier: String {
        String(format: "%.2f", finalMultiplier) + "x"
    }

    var formattedPnl: String {
        let sign = profit >= 0 ? "+" : "-"
        return "\(sign)$\(String(format: "%.2f", abs(profit)))"
    }

    var formattedPayout: String {
        let sign = profit >= 0 ? "+" : ""
        return sign + String(format: "%.0f", profit)
    }
}

// MARK: - Price Tick

struct PriceTick: Sendable {
    let price: Double
    let timestamp: Date
}

// MARK: - Navigation

enum AppRoute: Hashable {
    case lobby
    case liveRun(RunConfig)
    case result(RunResult)
    case howItWorks
    case history
}
