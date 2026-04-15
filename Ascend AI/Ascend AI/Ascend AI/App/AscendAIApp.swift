import SwiftUI
import RevenueCat

@main
struct AscendAIApp: App {
    @State private var purchaseService = PurchaseService.shared
    @AppStorage("onboardingComplete") private var onboardingComplete = false

    init() {
        PurchaseService.shared.configure()
        configureAppearance()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(purchaseService)
                .task {
                    await purchaseService.refreshStatus()
                    if onboardingComplete {
                        await NotificationService.shared.rescheduleIfNeeded()
                        NotificationService.shared.scheduleComebackNudge()
                    }
                }
        }
    }

    private func configureAppearance() {
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithTransparentBackground()
        navAppearance.backgroundColor = .clear
        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance

        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithOpaqueBackground()
        tabAppearance.backgroundColor = UIColor(red: 0x0A/255.0, green: 0x0A/255.0, blue: 0x0A/255.0, alpha: 1)
        UITabBar.appearance().standardAppearance = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance
    }
}
