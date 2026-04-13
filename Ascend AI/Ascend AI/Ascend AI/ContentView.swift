import SwiftUI

struct ContentView: View {
    @AppStorage("onboardingComplete") private var onboardingComplete = false
    @State private var viewModel = DashboardViewModel()
    @State private var progressViewModel = ProgressViewModel()
    @State private var settingsViewModel = SettingsViewModel()

    var body: some View {
        if onboardingComplete {
            TabView {
                DashboardView()
                    .tabItem {
                        Label("Home", systemImage: "house")
                    }
                ProgressScreenView()
                    .environment(progressViewModel)
                    .tabItem {
                        Label("Progress", systemImage: "chart.line.uptrend.xyaxis")
                    }
                SettingsView()
                    .environment(settingsViewModel)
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
}

#Preview {
    ContentView()
}
