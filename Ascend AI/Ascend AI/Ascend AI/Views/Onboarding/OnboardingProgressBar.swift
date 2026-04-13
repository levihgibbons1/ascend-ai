import SwiftUI

struct OnboardingProgressBar: View {
    let percent: CGFloat
    @State private var animatedPercent: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Theme.Colors.border)
                    .frame(height: 4)
                RoundedRectangle(cornerRadius: 2)
                    .fill(Theme.Colors.accent)
                    .frame(width: geo.size.width * (animatedPercent / 100), height: 4)
            }
        }
        .frame(height: 4)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.6)) {
                animatedPercent = percent
            }
        }
    }
}
