import SwiftUI

struct LobbyView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var accountStore: AccountStore
    @EnvironmentObject private var marketDataStore: MarketDataStore
    @StateObject private var viewModel = LobbyViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                marketSection
                betAmountSection
                autoCashOutSection
                launchSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .background(BulkieColors.background)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("MOON OR DOOM")
                    .font(BulkieFonts.rubik(24).weight(.heavy))
                    .foregroundStyle(BulkieColors.cashOutBg)
            }
        }
        .alert("Insufficient balance", isPresented: $viewModel.showInsufficientBalance) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("You do not have enough balance for this bet amount.")
        }
        .sheet(isPresented: $viewModel.showCustomBetSheet) {
            customBetSheet
                .presentationDetents([.medium])
        }
    }

    // MARK: - Markets

    private var marketSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Markets")

            VStack(spacing: 0) {
                ForEach(Array(MarketType.allCases.enumerated()), id: \.element.id) { index, market in
                    marketRow(market)
                    if index < MarketType.allCases.count - 1 {
                        Divider().padding(.leading, 56)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private func marketRow(_ market: MarketType) -> some View {
        let isSelected = viewModel.config.marketType == market
        let ticker = marketDataStore.tickers[market.internalSymbol]

        return Button {
            viewModel.selectMarket(market)
        } label: {
            HStack(spacing: 12) {
                marketIcon(market, isSelected: isSelected)

                VStack(alignment: .leading, spacing: 2) {
                    Text(market.displayName)
                        .font(BulkieFonts.body(15))
                        .foregroundStyle(BulkieColors.textPrimary)

                    if let ticker {
                        Text("24h Vol \(formatVolume(ticker.quoteVolume))")
                            .font(BulkieFonts.secondary(12))
                            .foregroundStyle(BulkieColors.textSecondary)
                    } else {
                        Text("24h Vol --")
                            .font(BulkieFonts.secondary(12))
                            .foregroundStyle(BulkieColors.textSecondary)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    if let ticker {
                        Text(formatPrice(ticker.markPrice))
                            .font(BulkieFonts.mono(15))
                            .foregroundStyle(BulkieColors.textPrimary)

                        changeLabel(ticker.priceChangePercent)
                    } else {
                        Text(market.referenceValue)
                            .font(BulkieFonts.mono(15))
                            .foregroundStyle(BulkieColors.textPrimary)

                        Text("--")
                            .font(BulkieFonts.secondary(12))
                            .foregroundStyle(BulkieColors.textSecondary)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
            .background(
                isSelected
                    ? BulkieColors.primaryAccent.opacity(0.06)
                    : Color.clear
            )
            .overlay(alignment: .leading) {
                if isSelected {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(BulkieColors.primaryAccent)
                        .frame(width: 3)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func marketIcon(_ market: MarketType, isSelected: Bool) -> some View {
        Text(market.shortName.prefix(1))
            .font(BulkieFonts.heading(12))
            .foregroundStyle(isSelected ? .white : BulkieColors.textPrimary)
            .frame(width: 32, height: 32)
            .background(isSelected ? BulkieColors.primaryAccent : BulkieColors.textSecondary.opacity(0.12))
            .clipShape(Circle())
    }

    private func changeLabel(_ percent: Double) -> some View {
        let isUp = percent >= 0
        return HStack(spacing: 2) {
            Image(systemName: isUp ? "arrow.up.right" : "arrow.down.right")
                .font(.system(size: 9, weight: .bold))
            Text(String(format: "%.2f%%", abs(percent)))
                .font(BulkieFonts.mono(12))
        }
        .foregroundStyle(isUp ? BulkieColors.safe : BulkieColors.critical)
    }

    // MARK: - Bet Amount

    private var betAmountSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Bet amount")

            HStack(spacing: 10) {
                ForEach(RunConfig.betPresets, id: \.self) { amount in
                    Button {
                        viewModel.selectBet(amount)
                    } label: {
                        Text("$\(Int(amount))")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PillButtonStyle(
                        isSelected: viewModel.config.betAmount == amount
                    ))
                }

                Button {
                    viewModel.showCustomBetSheet = true
                } label: {
                    Image(systemName: "plus")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PillButtonStyle(
                    isSelected: !RunConfig.betPresets.contains(viewModel.config.betAmount)
                ))
            }

            if !RunConfig.betPresets.contains(viewModel.config.betAmount) {
                Text("Custom: $\(Int(viewModel.config.betAmount))")
                    .font(BulkieFonts.secondary(12))
                    .foregroundStyle(BulkieColors.primaryAccent)
            }
        }
    }

    // MARK: - Custom Bet Sheet

    private var customBetSheet: some View {
        VStack(spacing: 24) {
            Text("Custom bet")
                .font(BulkieFonts.heading(17))
                .padding(.top, 20)

            Picker("Amount", selection: $viewModel.customBetAmount) {
                ForEach(viewModel.customBetOptions, id: \.self) { amount in
                    Text("$\(Int(amount))").tag(amount)
                }
            }
            .pickerStyle(.wheel)
            .frame(height: 180)

            Button {
                viewModel.applyCustomBet()
            } label: {
                Text("Confirm")
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
    }

    // MARK: - Auto Cash-Out

    private var autoCashOutSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Auto cash-out (optional)")

            VStack(spacing: 16) {
                HStack {
                    Toggle(isOn: $viewModel.config.autoCashOutEnabled) {
                        EmptyView()
                    }
                    .labelsHidden()
                    .tint(BulkieColors.secondaryAccent)

                    Spacer()

                    Text(autoCashOutLabel)
                        .font(BulkieFonts.secondary(15))
                        .foregroundStyle(BulkieColors.textSecondary)
                }

                if viewModel.config.autoCashOutEnabled {
                    VStack(spacing: 4) {
                        Slider(
                            value: $viewModel.config.autoCashOutMultiplier,
                            in: RunConfig.autoCashOutRange,
                            step: 0.1
                        )
                        .tint(BulkieColors.primaryAccent)

                        HStack {
                            Text("1.2x")
                            Spacer()
                            Text("10x")
                        }
                        .font(BulkieFonts.secondary(12))
                        .foregroundStyle(BulkieColors.textSecondary)
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .padding(16)
            .background(BulkieColors.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .animation(.easeInOut(duration: 0.25), value: viewModel.config.autoCashOutEnabled)
        }
    }

    private var autoCashOutLabel: String {
        if viewModel.config.autoCashOutEnabled {
            return "Cash out at \(String(format: "%.1f", viewModel.config.autoCashOutMultiplier))x"
        }
        return "Off"
    }

    // MARK: - Launch

    private var launchSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("A tiny drop in price can end the run, so choose when to jump out.")
                .font(BulkieFonts.secondary(12))
                .foregroundStyle(BulkieColors.textSecondary)

            Button {
                HapticService.launch()
                if let config = viewModel.validateAndLaunch(appState: appState) {
                    appState.navigate(to: .liveRun(config))
                }
            } label: {
                Text("LAUNCH")
            }
            .buttonStyle(CashOutButtonStyle())

            Button {
                appState.navigate(to: .howItWorks)
            } label: {
                Text("How it works")
                    .font(BulkieFonts.body(15))
                    .foregroundStyle(BulkieColors.primaryAccent)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Helpers

    private static let largePriceFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencySymbol = "$"
        f.maximumFractionDigits = 0
        f.minimumFractionDigits = 0
        return f
    }()

    private static let smallPriceFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencySymbol = "$"
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 2
        return f
    }()

    private func formatPrice(_ price: Double) -> String {
        let formatter = price > 1000 ? Self.largePriceFormatter : Self.smallPriceFormatter
        return formatter.string(from: NSNumber(value: price)) ?? "$\(Int(price))"
    }

    private func formatVolume(_ volume: Double) -> String {
        switch volume {
        case 1_000_000_000...: String(format: "$%.1fB", volume / 1_000_000_000)
        case 1_000_000...: String(format: "$%.1fM", volume / 1_000_000)
        case 1_000...: String(format: "$%.1fK", volume / 1_000)
        default: String(format: "$%.0f", volume)
        }
    }
}
