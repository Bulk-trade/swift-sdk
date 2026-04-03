import SwiftUI

@MainActor
final class LobbyViewModel: ObservableObject {
    @Published var config = RunConfig()
    @Published var showInsufficientBalance = false
    @Published var showCustomBetSheet = false
    @Published var customBetAmount: Double = 500

    func selectBet(_ amount: Double) {
        config.betAmount = amount
    }

    func selectMarket(_ type: MarketType) {
        config.marketType = type
    }

    func applyCustomBet() {
        config.betAmount = customBetAmount
        showCustomBetSheet = false
    }

    func validateAndLaunch(appState: AppState) -> RunConfig? {
        guard AccountStore.shared.availableBalance >= config.betAmount else {
            showInsufficientBalance = true
            return nil
        }
        return config
    }

    var customBetOptions: [Double] {
        let max = AccountStore.shared.availableBalance
        var options: [Double] = []
        var v = 500.0
        while v <= max {
            options.append(v)
            v += 500
        }
        if options.isEmpty { options = [500] }
        return options
    }
}

private extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
