import SwiftUI
import os.log

private let logger = Logger(subsystem: "com.bulkie.app", category: "AccountStore")

/// Manages account state sourced from Bulk WS account subscription.
@MainActor
final class AccountStore: ObservableObject {
    static let shared = AccountStore()

    @Published private(set) var totalBalance: Double = 0
    @Published private(set) var availableBalance: Double = 0
    @Published private(set) var unrealizedPnl: Double = 0
    @Published private(set) var positions: [WSPosition] = []
    @Published private(set) var isLoaded: Bool = false
    @Published private(set) var isRefreshing: Bool = false
    @Published private(set) var isTopUpInFlight: Bool = false

    private init() {}

    var hasOpenPosition: Bool { !positions.isEmpty }

    func position(for symbol: String) -> WSPosition? {
        positions.first { $0.symbol == symbol }
    }

    // MARK: - Apply updates from WS

    func applySnapshot(_ snapshot: WSAccountSnapshot) {
        totalBalance = snapshot.margin.totalBalance
        availableBalance = snapshot.margin.availableBalance
        unrealizedPnl = snapshot.margin.unrealizedPnl
        positions = snapshot.positions
        isLoaded = true
    }

    func applyMarginUpdate(_ update: WSMarginUpdate) {
        totalBalance = update.totalBalance
        availableBalance = update.availableBalance
        unrealizedPnl = update.unrealizedPnl
    }

    func applyPositionUpdate(_ update: WSPositionUpdate) {
        if let idx = positions.firstIndex(where: { $0.symbol == update.symbol }) {
            if update.size == 0 {
                positions.remove(at: idx)
            } else {
                positions[idx] = WSPosition(
                    symbol: update.symbol,
                    size: update.size,
                    price: update.price,
                    fairPrice: update.fairPrice,
                    unrealizedPnl: update.unrealizedPnl,
                    leverage: positions[idx].leverage,
                    liquidationPrice: positions[idx].liquidationPrice
                )
            }
        } else if update.size != 0 {
            positions.append(WSPosition(
                symbol: update.symbol,
                size: update.size,
                price: update.price,
                fairPrice: update.fairPrice,
                unrealizedPnl: update.unrealizedPnl,
                leverage: 0,
                liquidationPrice: 0
            ))
        }
    }

    // MARK: - Manual refresh & top-up

    func refreshBalance() async {
        guard let address = PrivyManager.shared.walletAddress else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            let account = try await BulkAPI.getFullAccount(pubkey: address)
            totalBalance = account.usdcBalance
            availableBalance = account.availableBalance
            isLoaded = true
            logger.info("refreshBalance: total=\(account.usdcBalance), available=\(account.availableBalance)")
        } catch {
            logger.error("refreshBalance failed: \(error)")
        }
    }

    func requestTopup() async throws {
        guard let address = PrivyManager.shared.walletAddress else {
            throw PrivyManagerError.noWallet
        }
        isTopUpInFlight = true
        defer { isTopUpInFlight = false }
        let payload = try await SigningService.signFaucetAction(user: address)
        try await BulkAPI.postAction(payload: payload)
        logger.info("requestTopup: faucet succeeded, refreshing balance")
        await refreshBalance()
    }

    /// Wire this store to the BulkSocket account stream.
    func startListening() {
        Task {
            await BulkSocket.shared.setAccountHandler { [weak self] message in
                Task { @MainActor [weak self] in
                    self?.handleAccountMessage(message)
                }
            }
        }
    }

    private func handleAccountMessage(_ message: WSAccountMessage) {
        switch message {
        case .snapshot(let s): applySnapshot(s)
        case .marginUpdate(let m): applyMarginUpdate(m)
        case .positionUpdate(let p): applyPositionUpdate(p)
        case .orderUpdate: break
        case .fill: break
        }
    }
}
