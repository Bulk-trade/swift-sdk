import SwiftUI

struct HowItWorksView: View {
    @Environment(\.dismiss) private var dismiss

    private let steps: [(icon: String, title: String, body: String)] = [
        (
            "number.circle",
            "Pick your bet",
            "Choose how much you want to risk on this run. Three preset amounts are available."
        ),
        (
            "paperplane",
            "Launch a run",
            "Once you launch, a multiplier starts climbing based on real-time market movement."
        ),
        (
            "chart.line.uptrend.xyaxis",
            "Watch the multiplier",
            "The multiplier grows as the market moves in your favor. The longer you stay, the higher it can go."
        ),
        (
            "exclamationmark.triangle",
            "But beware",
            "A tiny drop in the market can end your run instantly. If it crashes, you lose your bet."
        ),
        (
            "arrow.right.circle",
            "Eject to win",
            "Press Eject at any time to lock in the current multiplier and collect your payout. Timing is everything."
        ),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    stepRow(number: index + 1, step: step)
                }

                disclaimer
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .background(BulkieColors.background)
        .navigationTitle("How it works")
        .navigationBarTitleDisplayMode(.large)
    }

    private func stepRow(number: Int, step: (icon: String, title: String, body: String)) -> some View {
        HStack(alignment: .top, spacing: 16) {
            ZStack {
                Circle()
                    .fill(BulkieColors.primaryAccent.opacity(0.1))
                    .frame(width: 44, height: 44)
                Image(systemName: step.icon)
                    .font(.body.weight(.medium))
                    .foregroundStyle(BulkieColors.primaryAccent)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(step.title)
                    .font(BulkieFonts.heading(17))
                    .foregroundStyle(BulkieColors.textPrimary)
                Text(step.body)
                    .font(BulkieFonts.secondary(17))
                    .foregroundStyle(BulkieColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var disclaimer: some View {
        Text("Each run is independent. Past results do not affect future runs.")
            .font(BulkieFonts.secondary(13))
            .foregroundStyle(BulkieColors.textSecondary.opacity(0.7))
            .padding(.top, 8)
    }
}

#Preview {
    NavigationStack {
        HowItWorksView()
    }
}
