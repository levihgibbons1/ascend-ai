import SwiftUI

struct ProgressScreenView: View {
    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            Text("Progress")
                .font(Theme.Typography.headingLarge())
                .foregroundColor(Theme.Colors.textPrimary)
        }
    }
}
