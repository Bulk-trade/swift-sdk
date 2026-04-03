import SwiftUI

struct LiveRunView: View {
    @EnvironmentObject private var appState: AppState

    @StateObject private var viewModel: LiveRunViewModel

    init(config: RunConfig) {
        _viewModel = StateObject(wrappedValue: LiveRunViewModel(
            config: config,
            priceService: BulkPriceService()
        ))
    }

    var body: some View {
        ZStack {
            BulkieColors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                chartArea
                hudPanel
                actionButtons
            }

            sloganOverlay

            if let countdown = viewModel.countdownValue {
                countdownOverlay(value: countdown)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { viewModel.startRun() }
        .onChange(of: viewModel.isFinished) { _, finished in
            if finished { handleFinished() }
        }
        .alert("Launch failed", isPresented: launchErrorBinding) {
            Button("Back to lobby", role: .cancel) {
                appState.pop()
            }
        } message: {
            Text(viewModel.launchError ?? "An unknown error occurred.")
        }
    }

    private var launchErrorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.launchError != nil },
            set: { if !$0 { viewModel.launchError = nil } }
        )
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            Text(viewModel.formattedTime)
                .font(BulkieFonts.mono(15))
                .foregroundStyle(BulkieColors.textSecondary)

            Spacer()

            Text(viewModel.config.marketType.displayName)
                .font(BulkieFonts.body(15))
                .foregroundStyle(BulkieColors.textPrimary)

            Spacer()

            ConnectionDot(status: .connected)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    // MARK: - Chart

    private var chartArea: some View {
        LiveChartView(
            points: viewModel.chartPoints,
            riskLevel: viewModel.riskLevel
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 12)
    }

    // MARK: - HUD

    private var hudPanel: some View {
        VStack(spacing: 4) {
            Text(viewModel.formattedPnl)
                .font(BulkieFonts.rubik(48).weight(.heavy))
                .foregroundStyle(viewModel.currentPnl >= 0 ? BulkieColors.safe : BulkieColors.critical)
                .contentTransition(.numericText())
                .animation(.easeOut(duration: 0.15), value: viewModel.payout)

            Text(viewModel.formattedMultiplier)
                .font(BulkieFonts.mono(20))
                .foregroundStyle(BulkieColors.textSecondary)
                .contentTransition(.numericText())
                .animation(.easeOut(duration: 0.15), value: viewModel.multiplier)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                cashOutButton
                if viewModel.config.autoCashOutEnabled {
                    VStack(spacing: 2) {
                        Text("Auto")
                            .font(BulkieFonts.secondary(11))
                        Text(String(format: "%.1fx", viewModel.config.autoCashOutMultiplier))
                            .font(BulkieFonts.mono(12))
                    }
                    .foregroundStyle(BulkieColors.textSecondary)
                    .frame(width: 50)
                }
            }

            addButton
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 32)
    }

    private var cashOutButton: some View {
        Button {
            viewModel.eject()
        } label: {
            Text("CASH OUT")
                .font(BulkieFonts.rubik(24).weight(.heavy))
                .foregroundStyle(BulkieColors.buttonLabel)
                .padding(.horizontal, 32)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(BulkieColors.cashOutBg)
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .inset(by: 0.5)
                        .stroke(BulkieColors.cashOutStroke, lineWidth: 1)
                )
        }
        .disabled(viewModel.status != .live)
        .opacity(viewModel.status == .live ? 1 : 0.5)
    }

    private var addButton: some View {
        Button {
            viewModel.addToPosition()
        } label: {
            Text("ADD")
                .font(BulkieFonts.rubik(24).weight(.heavy))
                .foregroundStyle(BulkieColors.buttonLabel)
                .padding(.horizontal, 32)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(BulkieColors.addBg)
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .inset(by: 0.5)
                        .stroke(BulkieColors.addStroke, lineWidth: 1)
                )
        }
        .disabled(viewModel.status != .live || viewModel.isAdding)
        .opacity(viewModel.status == .live && !viewModel.isAdding ? 1 : 0.5)
    }

    // MARK: - Slogan Overlay

    private var sloganOverlay: some View {
        ZStack {
            if let slogan = viewModel.sloganText {
                Text(slogan)
                    .font(BulkieFonts.rubik(28).weight(.heavy))
                    .foregroundStyle(sloganColor)
                    .shadow(color: sloganColor.opacity(0.4), radius: 10)
                    .transition(
                        .asymmetric(
                            insertion: .scale(scale: 0.5).combined(with: .opacity),
                            removal: .opacity.combined(with: .move(edge: .top))
                        )
                    )
                    .id(slogan)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: viewModel.sloganText)
        .allowsHitTesting(false)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .offset(y: -60)
    }

    private var sloganColor: Color {
        viewModel.sloganIsAdd ? BulkieColors.addBg : BulkieColors.sloganPink
    }

    // MARK: - Countdown Overlay

    @ViewBuilder
    private func countdownOverlay(value: Int) -> some View {
        ZStack {
            BulkieColors.background.opacity(0.92).ignoresSafeArea()
                .background(.ultraThinMaterial)

            if value > 0 {
                Text("\(value)")
                    .font(.system(size: 120, weight: .black, design: .rounded))
                    .foregroundStyle(BulkieColors.textPrimary)
                    .id(value)
                    .transition(.scale(scale: 2).combined(with: .opacity))
                    .animation(.easeOut(duration: 0.5), value: value)
            } else {
                Text("GO")
                    .font(.system(size: 80, weight: .black, design: .rounded))
                    .foregroundStyle(BulkieColors.safe)
                    .transition(.scale(scale: 2).combined(with: .opacity))
            }
        }
    }

    // MARK: - Navigation

    private func handleFinished() {
        guard let result = viewModel.result else { return }
        appState.recordRun(result)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            appState.pop()
            appState.navigate(to: .result(result))
        }
    }
}
