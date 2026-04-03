import SwiftUI

struct ResultView: View {
    @EnvironmentObject private var appState: AppState
    let result: RunResult

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            resultIcon
            titleSection
            statsSection
            flavourText

            Spacer()

            actionButtons
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 32)
        .background(BulkieColors.background)
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: - Icon

    private var resultIcon: some View {
        ZStack {
            Circle()
                .fill(iconColor.opacity(0.1))
                .frame(width: 80, height: 80)

            Image(systemName: result.isWin ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.system(size: 40))
                .foregroundStyle(iconColor)
        }
    }

    private var iconColor: Color {
        result.isWin ? BulkieColors.safe : BulkieColors.critical
    }

    // MARK: - Title

    private var titleSection: some View {
        Text(titleText)
            .font(BulkieFonts.heading(22))
            .foregroundStyle(BulkieColors.textPrimary)
            .multilineTextAlignment(.center)
    }

    private var titleText: String {
        if result.isWin {
            return "You cashed out"
        }
        if result.didEject {
            return "You lost"
        }
        return "The run ended"
    }

    // MARK: - Stats

    private var statsSection: some View {
        VStack(spacing: 12) {
            Text(result.formattedPnl)
                .font(BulkieFonts.rubik(40).weight(.heavy))
                .foregroundStyle(result.profit >= 0 ? BulkieColors.safe : BulkieColors.critical)

            HStack(spacing: 20) {
                statPill(label: "Bet", value: "$\(Int(result.config.betAmount))")
                statPill(label: "Multiplier", value: result.formattedMultiplier)
                statPill(label: "Duration", value: formattedDuration)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(BulkieColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func statPill(label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(BulkieFonts.secondary(12))
                .foregroundStyle(BulkieColors.textSecondary)
            Text(value)
                .font(BulkieFonts.body(15))
                .foregroundStyle(BulkieColors.textPrimary)
        }
    }

    private var formattedDuration: String {
        let seconds = Int(result.duration)
        if seconds < 60 {
            return "\(seconds)s"
        }
        return "\(seconds / 60)m \(seconds % 60)s"
    }

    // MARK: - Flavour

    private var flavourText: some View {
        Text(randomFlavour)
            .font(BulkieFonts.secondary(17))
            .foregroundStyle(BulkieColors.textSecondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
    }

    private var randomFlavour: String {
        if result.isWin {
            return [
                "You stepped off just before the drop.",
                "That was a precise exit.",
                "You turned a small bet into a bigger one.",
            ].randomElement() ?? ""
        }
        if result.didEject && result.profit < 0 {
            return [
                "You got out, but the timing was off.",
                "Sometimes the exit costs more than staying.",
            ].randomElement() ?? ""
        }
        return [
            "A tiny drop ended the run.",
            "The climb stopped in a split second.",
            "You stayed in until the very end.",
        ].randomElement() ?? ""
    }

    // MARK: - Actions

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                appState.popToRoot()
                appState.navigate(to: .lobby)
            } label: {
                Text("TRY AGAIN")
            }
            .buttonStyle(CashOutButtonStyle())

            Button {
                appState.popToRoot()
            } label: {
                Text("Back to home")
                    .font(BulkieFonts.body(15))
                    .foregroundStyle(BulkieColors.primaryAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
        }
    }
}

#Preview("Win") {
    ResultView(result: RunResult(
        id: UUID(),
        config: RunConfig(),
        finalMultiplier: 3.2,
        payout: 320,
        didEject: true,
        duration: 14.3
    ))
    .environmentObject(AppState())
}

#Preview("Loss") {
    ResultView(result: RunResult(
        id: UUID(),
        config: RunConfig(),
        finalMultiplier: 1.03,
        payout: 0,
        didEject: false,
        duration: 2.1
    ))
    .environmentObject(AppState())
}
