import SwiftUI

@MainActor
final class LiveRunViewModel: ObservableObject {

    // MARK: - Published state

    @Published private(set) var multiplier: Double = 1.0
    @Published private(set) var payout: Double = 0
    @Published private(set) var riskLevel: RiskLevel = .safe
    @Published private(set) var status: RunStatus = .idle
    @Published private(set) var elapsedTime: TimeInterval = 0
    @Published private(set) var chartPoints: [ChartPoint] = []
    @Published var launchError: String?
    @Published private(set) var isFinished = false
    @Published private(set) var countdownValue: Int? = nil
    @Published private(set) var sloganText: String? = nil
    @Published private(set) var sloganIsAdd = false
    @Published private(set) var isAdding = false
    @Published private(set) var totalBet: Double = 0

    var currentPnl: Double { payout - totalBet }

    var formattedPnl: String {
        let sign = currentPnl >= 0 ? "+" : "-"
        return "\(sign)$\(String(format: "%.2f", abs(currentPnl)))"
    }

    // MARK: - Configuration

    let config: RunConfig
    private let priceService: any PriceServiceProtocol
    private let engine: GameEngine

    // MARK: - Position tracking

    private var positionSize: Double = 0
    private var positionSymbol: String { config.marketType.internalSymbol }

    // MARK: - Internal state

    private var gameStartDate: Date?
    nonisolated(unsafe) private var priceTask: Task<Void, Never>?
    nonisolated(unsafe) private var timerTask: Task<Void, Never>?
    private var lastUIUpdate: Date = .distantPast
    private let minFrameInterval: TimeInterval = 1.0 / 60.0
    private var isClosing = false
    private var lastSloganBracket: Int = -1
    nonisolated(unsafe) private var sloganTask: Task<Void, Never>?

    // MARK: - Init

    init(config: RunConfig, priceService: any PriceServiceProtocol) {
        self.config = config
        self.engine = GameEngine(betAmount: config.betAmount, leverageFactor: BulkConfig.gameLeverage)
        self.priceService = priceService
        self.payout = config.betAmount
        self.totalBet = config.betAmount
    }

    deinit {
        priceTask?.cancel()
        timerTask?.cancel()
        sloganTask?.cancel()
    }

    // MARK: - Public actions

    func startRun() {
        guard status == .idle else { return }
        status = .launching
        launchError = nil
        HapticService.launch()

        Task {
            async let orderTask: TradingService.OpenResult = TradingService.shared.openLong(
                symbol: positionSymbol,
                betAmount: config.betAmount
            )

            async let countdownTask: Void = runCountdown()

            do {
                let result = try await orderTask
                await countdownTask

                positionSize = result.size
                engine.setEntryPrice(result.entryPrice)
                gameStartDate = Date.now
                status = .live
                startTimer()
                startPriceListener()
            } catch {
                await countdownTask
                countdownValue = nil
                launchError = error.localizedDescription
                status = .idle
            }
        }
    }

    private func runCountdown() async {
        for i in stride(from: 3, through: 1, by: -1) {
            countdownValue = i
            HapticService.countdown()
            try? await Task.sleep(for: .seconds(1))
        }
        countdownValue = 0
        try? await Task.sleep(for: .milliseconds(400))
        countdownValue = nil
    }

    func eject() {
        guard status == .live, !isClosing else { return }
        isClosing = true
        HapticService.eject()
        let finalMultiplier = multiplier
        let currentPayout = payout
        let bet = totalBet
        status = .ejected(multiplier: finalMultiplier)
        stopAll()

        Task {
            do {
                let close = try await TradingService.shared.closeLongWithRetry(
                    symbol: positionSymbol,
                    size: positionSize
                )
                let change = (close.exitPrice - engine.entryPrice) / engine.entryPrice
                let realMultiplier = max(0, 1.0 + change * BulkConfig.gameLeverage)
                let realPayout = bet * realMultiplier
                buildResult(multiplier: realMultiplier, payout: realPayout, ejected: true, bet: bet)
            } catch {
                buildResult(multiplier: finalMultiplier, payout: currentPayout, ejected: true, bet: bet)
            }
            isClosing = false
        }
    }

    static let addAmount: Double = 50

    func addToPosition() {
        guard status == .live, !isClosing, !isAdding else { return }
        isAdding = true
        HapticService.launch()

        Task {
            do {
                let oldSize = positionSize
                let result = try await TradingService.shared.addToLong(
                    symbol: positionSymbol,
                    betAmount: Self.addAmount
                )
                positionSize += result.size
                engine.addToPosition(
                    additionalBet: Self.addAmount,
                    fillPrice: result.entryPrice,
                    newTotalSize: positionSize,
                    oldSize: oldSize
                )
                totalBet = engine.betAmount
                showSlogan("$\(Int(Self.addAmount)) Bet", isAdd: true)
            } catch {
                // Non-fatal: the add simply didn't execute
            }
            isAdding = false
        }
    }

    func cancel() {
        stopAll()
        if positionSize > 0 && !isClosing {
            isClosing = true
            Task {
                _ = try? await TradingService.shared.closeLongWithRetry(
                    symbol: positionSymbol,
                    size: positionSize
                )
                isClosing = false
            }
        }
        status = .idle
    }

    // MARK: - Result

    private(set) var result: RunResult?

    private func buildResult(multiplier: Double, payout: Double, ejected: Bool, bet: Double? = nil) {
        var adjustedConfig = config
        if let bet { adjustedConfig.betAmount = bet }
        result = RunResult(
            id: UUID(),
            config: adjustedConfig,
            finalMultiplier: multiplier,
            payout: payout,
            didEject: ejected,
            duration: engine.elapsed
        )
        isFinished = true
    }

    // MARK: - Price stream

    private func startPriceListener() {
        priceTask = Task { [weak self] in
            guard let self else { return }
            let stream = priceService.priceStream(for: config.marketType)

            for await tick in stream {
                guard !Task.isCancelled else { break }
                self.processTick(tick)
                if self.status.isTerminal { break }
            }
        }
    }

    private func processTick(_ tick: PriceTick) {
        let result = engine.processTick(tick.price)

        if let start = gameStartDate {
            let elapsed = tick.timestamp.timeIntervalSince(start)
            chartPoints.append(ChartPoint(time: elapsed, price: tick.price))
        }

        let now = Date.now
        guard now.timeIntervalSince(lastUIUpdate) >= minFrameInterval else { return }
        lastUIUpdate = now

        multiplier = result.multiplier
        payout = result.payout
        riskLevel = result.riskLevel
        updateSlogan()

        if config.autoCashOutEnabled && result.multiplier >= config.autoCashOutMultiplier {
            eject()
            return
        }

        if result.crashed && !isClosing {
            isClosing = true
            HapticService.crash()
            let crashMultiplier = result.multiplier
            let crashPayout = result.payout
            let bet = totalBet
            status = .crashed(multiplier: crashMultiplier)
            stopAll()

            Task {
                do {
                    let close = try await TradingService.shared.closeLongWithRetry(
                        symbol: positionSymbol,
                        size: positionSize
                    )
                    let change = (close.exitPrice - engine.entryPrice) / engine.entryPrice
                    let realMult = max(0, 1.0 + change * BulkConfig.gameLeverage)
                    let realPayout = bet * realMult
                    buildResult(multiplier: realMult, payout: realPayout, ejected: false, bet: bet)
                } catch {
                    buildResult(multiplier: crashMultiplier, payout: crashPayout, ejected: false, bet: bet)
                }
                isClosing = false
            }
        }
    }

    // MARK: - Timer

    private func startTimer() {
        timerTask = Task { [weak self] in
            let start = Date.now
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                guard let self else { break }
                self.elapsedTime = Date.now.timeIntervalSince(start)
            }
        }
    }

    // MARK: - PnL Slogans

    private static let positiveSlogans: [[String]] = [
        ["Nice.", "Looking good.", "Keep it up."],
        ["Sweet.", "On a roll.", "Hell yeah."],
        ["Let's go!", "Printing money.", "Cash machine."],
        ["Unstoppable.", "To the moon.", "God mode."],
    ]

    private static let negativeSlogans: [[String]] = [
        ["Ouch.", "Hang in there.", "It'll come back."],
        ["Getting rough.", "Hold your nerve.", "Painful."],
        ["Uh oh.", "This hurts.", "Abort?"],
    ]

    private func updateSlogan() {
        let pnlPercent = totalBet > 0 ? (currentPnl / totalBet) * 100 : 0
        let bracket: Int
        if pnlPercent >= 50 { bracket = 7 }
        else if pnlPercent >= 20 { bracket = 6 }
        else if pnlPercent >= 5 { bracket = 5 }
        else if pnlPercent >= 1 { bracket = 4 }
        else if pnlPercent <= -15 { bracket = 3 }
        else if pnlPercent <= -5 { bracket = 2 }
        else if pnlPercent <= -1 { bracket = 1 }
        else { bracket = 0 }

        guard bracket != lastSloganBracket, bracket != 0 else { return }
        lastSloganBracket = bracket

        let text: String
        if bracket >= 4 {
            let idx = min(bracket - 4, Self.positiveSlogans.count - 1)
            text = Self.positiveSlogans[idx].randomElement() ?? ""
        } else {
            let idx = min(bracket - 1, Self.negativeSlogans.count - 1)
            text = Self.negativeSlogans[idx].randomElement() ?? ""
        }

        showSlogan(text)
    }

    private func showSlogan(_ text: String, isAdd: Bool = false) {
        sloganTask?.cancel()
        sloganText = text.uppercased()
        sloganIsAdd = isAdd
        sloganTask = Task {
            try? await Task.sleep(for: .seconds(1.8))
            guard !Task.isCancelled else { return }
            sloganText = nil
            sloganIsAdd = false
        }
    }

    // MARK: - Cleanup

    private func stopAll() {
        priceTask?.cancel()
        timerTask?.cancel()
        sloganTask?.cancel()
    }
}

// MARK: - Timer Formatting

extension LiveRunViewModel {
    var formattedTime: String {
        let minutes = Int(elapsedTime) / 60
        let seconds = Int(elapsedTime) % 60
        let tenths = Int((elapsedTime.truncatingRemainder(dividingBy: 1)) * 10)
        return String(format: "%02d:%02d.%d", minutes, seconds, tenths)
    }

    var formattedMultiplier: String {
        String(format: "%.2f", multiplier) + "x"
    }

    var formattedPayout: String {
        String(format: "%.0f", payout)
    }
}
