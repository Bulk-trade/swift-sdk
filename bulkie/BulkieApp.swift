import SwiftUI

@main
struct BulkieApp: App {
    @StateObject private var privyManager = PrivyManager.shared
    @StateObject private var accountStore = AccountStore.shared
    @StateObject private var marketDataStore = MarketDataStore.shared
    @StateObject private var appState = AppState()

    init() {
        let scrollEdge = UINavigationBarAppearance()
        scrollEdge.configureWithTransparentBackground()
        scrollEdge.largeTitleTextAttributes = [.font: BulkieFonts.navLarge]
        scrollEdge.titleTextAttributes = [.font: BulkieFonts.navInline]

        let bgColor = UIColor(red: 229/255, green: 227/255, blue: 223/255, alpha: 1)
        let textColor = UIColor(red: 42/255, green: 24/255, blue: 9/255, alpha: 1)

        scrollEdge.largeTitleTextAttributes[.foregroundColor] = textColor
        scrollEdge.titleTextAttributes[.foregroundColor] = textColor

        let standard = UINavigationBarAppearance()
        standard.configureWithOpaqueBackground()
        standard.backgroundColor = bgColor
        standard.largeTitleTextAttributes = [.font: BulkieFonts.navLarge, .foregroundColor: textColor]
        standard.titleTextAttributes = [.font: BulkieFonts.navInline, .foregroundColor: textColor]

        UINavigationBar.appearance().scrollEdgeAppearance = scrollEdge
        UINavigationBar.appearance().standardAppearance = standard
    }

    var body: some Scene {
        WindowGroup {
            AuthGateView()
                .environmentObject(privyManager)
                .environmentObject(accountStore)
                .environmentObject(marketDataStore)
                .environmentObject(appState)
                .preferredColorScheme(.light)
        }
    }
}
