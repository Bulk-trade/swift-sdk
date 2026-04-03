import SwiftUI

struct AuthGateView: View {
    @EnvironmentObject private var privyManager: PrivyManager
    @EnvironmentObject private var accountStore: AccountStore
    @EnvironmentObject private var appState: AppState

    var body: some View {
        Group {
            switch privyManager.authState {
            case .notReady:
                splashView
            case .unauthenticated:
                LoginView()
            case .authenticated:
                if privyManager.isBootstrapping {
                    bootstrapView
                } else {
                    mainApp
                }
            }
        }
        .task {
            await privyManager.checkAuth()
        }
    }

    private var splashView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .controlSize(.large)
                .tint(BulkieColors.primaryAccent)
            Text("Loading...")
                .font(BulkieFonts.secondary(17))
                .foregroundStyle(BulkieColors.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BulkieColors.background)
    }

    private var bootstrapView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .controlSize(.large)
                .tint(BulkieColors.primaryAccent)
            Text("Setting up your account...")
                .font(BulkieFonts.secondary(17))
                .foregroundStyle(BulkieColors.textSecondary)

            if let error = privyManager.bootError {
                Text(error)
                    .font(BulkieFonts.secondary(12))
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)

                Button("Retry") {
                    Task { await privyManager.runPostLoginBootstrap() }
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BulkieColors.background)
    }

    private var mainApp: some View {
        NavigationStack(path: $appState.navigationPath) {
            HomeView()
                .navigationDestination(for: AppRoute.self) { route in
                    switch route {
                    case .lobby:
                        LobbyView()
                    case .liveRun(let config):
                        LiveRunView(config: config)
                    case .result(let result):
                        ResultView(result: result)
                    case .howItWorks:
                        HowItWorksView()
                    case .history:
                        HistoryView()
                    }
                }
        }
        .tint(BulkieColors.primaryAccent)
    }
}
