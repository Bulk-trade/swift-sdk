import SwiftUI

@MainActor
final class AppState: ObservableObject {
    @Published var navigationPath = NavigationPath()
    @Published var runHistory: [RunResult] = []

    // MARK: - Navigation

    func navigate(to route: AppRoute) {
        navigationPath.append(route)
    }

    func popToRoot() {
        navigationPath = NavigationPath()
    }

    func pop() {
        guard !navigationPath.isEmpty else { return }
        navigationPath.removeLast()
    }

    // MARK: - Run lifecycle

    func recordRun(_ result: RunResult) {
        runHistory.insert(result, at: 0)
    }
}
