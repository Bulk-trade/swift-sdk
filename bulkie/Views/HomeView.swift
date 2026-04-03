import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var accountStore: AccountStore
    @EnvironmentObject private var privyManager: PrivyManager

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                balanceStrip
                moonOrDoomCard
                proCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .background(BulkieColors.background)
        .navigationTitle("hey, bulkie!")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 16) {
                    Button {
                        appState.navigate(to: .history)
                    } label: {
                        Image(systemName: "clock.arrow.circlepath")
                            .foregroundStyle(BulkieColors.textSecondary)
                    }
                    Button {
                        privyManager.logout()
                    } label: {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                            .foregroundStyle(BulkieColors.textSecondary)
                    }
                }
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        Text("Pick a mission to play.")
            .font(BulkieFonts.secondary(17))
            .foregroundStyle(BulkieColors.textSecondary)
    }

    // MARK: - Balance

    @State private var topUpError: String?

    private var balanceStrip: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Balance")
                        .font(BulkieFonts.secondary(15))
                        .foregroundStyle(BulkieColors.textSecondary)
                    Text(formattedBalance)
                        .font(BulkieFonts.heading(28))
                        .foregroundStyle(BulkieColors.textPrimary)
                        .contentTransition(.numericText())
                }

                Spacer()

                HStack(spacing: 12) {
                    Button {
                        Task { await accountStore.refreshBalance() }
                    } label: {
                        Group {
                            if accountStore.isRefreshing {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                Image(systemName: "arrow.clockwise")
                            }
                        }
                        .frame(width: 36, height: 36)
                        .background(BulkieColors.surface)
                        .clipShape(Circle())
                    }
                    .disabled(accountStore.isRefreshing)
                    .foregroundStyle(BulkieColors.textSecondary)

                    Button {
                        Task {
                            topUpError = nil
                            do {
                                try await accountStore.requestTopup()
                            } catch {
                                topUpError = error.localizedDescription
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            if accountStore.isTopUpInFlight {
                                ProgressView()
                                    .controlSize(.small)
                                    .tint(.white)
                            } else {
                                Image(systemName: "plus")
                                    .font(BulkieFonts.heading(15))
                            }
                            Text("Top up")
                                .font(BulkieFonts.body(15))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(BulkieColors.secondaryAccent)
                        .clipShape(Capsule())
                    }
                    .disabled(accountStore.isTopUpInFlight)
                }
            }

            if let error = topUpError {
                Text(error)
                    .font(BulkieFonts.secondary(12))
                    .foregroundStyle(BulkieColors.critical)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 8)
            }
        }
        .padding(20)
        .glassCard()
    }

    private static let balanceFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencySymbol = "$"
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 2
        return f
    }()

    private var formattedBalance: String {
        Self.balanceFormatter.string(from: NSNumber(value: accountStore.totalBalance)) ?? "$0.00"
    }

    // MARK: - Moon or Doom Card

    private var moonOrDoomCard: some View {
        Button {
            appState.navigate(to: .lobby)
        } label: {
            ZStack(alignment: .bottomLeading) {
                Image("moonordoom")
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(maxWidth: .infinity)
                    .frame(height: 220)

                LinearGradient(
                    colors: [.clear, .black.opacity(0.6)],
                    startPoint: .init(x: 0.5, y: 0.3),
                    endPoint: .bottom
                )

                VStack(alignment: .leading, spacing: 6) {
                    Spacer()

                    Text("Moon or Doom")
                        .font(BulkieFonts.heading(22))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.4), radius: 6, y: 2)

                    Text("Launch a run, watch the multiplier climb, and decide when to jump out.")
                        .font(BulkieFonts.secondary(15))
                        .foregroundStyle(.white.opacity(0.85))
                        .shadow(color: .black.opacity(0.3), radius: 4, y: 1)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(24)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 220)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.1), radius: 16, y: 8)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Pro Card

    private var proCard: some View {
        ZStack(alignment: .bottomLeading) {
            Image("perps")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(maxWidth: .infinity)
                .frame(height: 200)

            LinearGradient(
                colors: [.clear, .black.opacity(0.6)],
                startPoint: .init(x: 0.5, y: 0.3),
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 6) {
                Spacer()

                Text("Pro")
                    .font(BulkieFonts.heading(22))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.4), radius: 6, y: 2)

                Text("Trade perps with 50x leverage and unified margin account")
                    .font(BulkieFonts.secondary(15))
                    .foregroundStyle(.white.opacity(0.85))
                    .shadow(color: .black.opacity(0.3), radius: 4, y: 1)
                    .fixedSize(horizontal: false, vertical: true)

                Text("Coming soon")
                    .font(BulkieFonts.body(12))
                    .foregroundStyle(.white.opacity(0.6))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
            }
            .padding(24)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 200)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.1), radius: 16, y: 8)
    }
}
