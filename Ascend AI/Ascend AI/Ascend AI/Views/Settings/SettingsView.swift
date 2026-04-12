import SwiftUI

struct SettingsView: View {
    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            Text("Settings")
                .font(Theme.Typography.headingLarge())
                .foregroundColor(Theme.Colors.textPrimary)
        }
    }
}
