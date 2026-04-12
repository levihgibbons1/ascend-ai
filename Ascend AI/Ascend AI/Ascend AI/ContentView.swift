import SwiftUI

struct ContentView: View {
    @AppStorage("onboardingComplete") private var onboardingComplete = false
    @State private var viewModel = DashboardViewModel()

    var body: some View {
        if onboardingComplete {
            TabView {
                DashboardView()
                    .tabItem {
                        Label("Home", systemImage: "house")
                    }
                ProgressScreenView()
                    .tabItem {
                        Label("Progress", systemImage: "chart.line.uptrend.xyaxis")
                    }
                SettingsView()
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
