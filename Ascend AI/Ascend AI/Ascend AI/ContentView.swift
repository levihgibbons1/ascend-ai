import SwiftUI

struct ContentView: View {
    @AppStorage("onboardingComplete") private var onboardingComplete = false
    @State private var viewModel = DashboardViewModel()
    @State private var progressViewModel = ProgressViewModel()
    @State private var settingsViewModel = SettingsViewModel()
    @State private var selectedTab: Int = 0
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if onboardingComplete {
                TabView(selection: $selectedTab) {
                    DashboardView(selectedTab: $selectedTab)
                        .toolbarBackground(Theme.Colors.background, for: .tabBar)
                        .toolbarBackground(.visible, for: .tabBar)
                        .tag(0)
                        .tabItem {
                            Label("Home", systemImage: "house")
                        }
                    ProgressScreenView()
                        .environment(progressViewModel)
                        .toolbarBackground(Theme.Colors.background, for: .tabBar)
                        .toolbarBackground(.visible, for: .tabBar)
                        .tag(1)
                        .tabItem {
                            Label("Progress", systemImage: "chart.line.uptrend.xyaxis")
                        }
                    SettingsView()
                        .environment(settingsViewModel)
                        .toolbarBackground(Theme.Colors.background, for: .tabBar)
                        .toolbarBackground(.visible, for: .tabBar)
                        .tag(2)
                        .tabItem {
                            Label("Settings", systemImage: "gearshape")
                        }
                }
                .tint(Theme.Colors.accent)
                .environment(viewModel)
            } else {
                OnboardingCoordinator()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await PurchaseService.shared.refreshStatus() }
            }
        }
    }
}

#Preview {
    ContentView()
}
