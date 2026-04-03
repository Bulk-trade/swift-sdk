import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        Group {
            if appState.runHistory.isEmpty {
                emptyState
            } else {
                historyList
            }
        }
        .background(BulkieColors.background)
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.large)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "clock")
                .font(.system(size: 40))
                .foregroundStyle(BulkieColors.textSecondary.opacity(0.4))
            Text("No runs yet")
                .font(BulkieFonts.heading(17))
                .foregroundStyle(BulkieColors.textSecondary)
            Text("Your completed runs will appear here.")
                .font(BulkieFonts.secondary(17))
                .foregroundStyle(BulkieColors.textSecondary.opacity(0.7))
            Spacer()
        }
    }

    private var historyList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(appState.runHistory, id: \.id) { run in
                    runRow(run)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
        }
    }

    private func runRow(_ run: RunResult) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(run.config.marketType.displayName)
                    .font(BulkieFonts.body(15))
                    .foregroundStyle(BulkieColors.textPrimary)

                Text("Bet: \(String(format: "%.0f", run.config.betAmount))")
                    .font(BulkieFonts.secondary(12))
                    .foregroundStyle(BulkieColors.textSecondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(run.formattedMultiplier)
                    .font(BulkieFonts.mono(15))
                    .foregroundStyle(BulkieColors.textPrimary)

                Text(run.formattedPayout)
                    .font(BulkieFonts.mono(12))
                    .foregroundStyle(
                        run.isWin ? BulkieColors.secondaryAccent : BulkieColors.critical
                    )
            }

            Image(systemName: run.isWin ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(run.isWin ? BulkieColors.secondaryAccent : BulkieColors.critical)
                .font(.body)
                .padding(.leading, 8)
        }
        .padding(16)
        .background(BulkieColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

#Preview {
    NavigationStack {
        HistoryView()
    }
    .environmentObject({
        let state = AppState()
        state.runHistory = [
            RunResult(id: UUID(), config: RunConfig(), finalMultiplier: 3.2, payout: 320, didEject: true, duration: 14),
            RunResult(id: UUID(), config: RunConfig(betAmount: 500, marketType: .bit), finalMultiplier: 1.03, payout: 0, didEject: false, duration: 2),
        ]
        return state
    }())
}
