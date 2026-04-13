import SwiftUI

struct WelcomeView: View {
    let onNext: () -> Void

    @State private var appeared = false

    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(
                colors: [Theme.Colors.surfaceElevated, Color(hex: "0D0D0D")],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Text("[ HERO PHOTO ]")
                .font(.system(size: 14))
                .tracking(1)
                .foregroundColor(Theme.Colors.textTertiary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Color.black.opacity(0.6)
                .ignoresSafeArea()

            AnimatedGoldSpheres()

            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ascend To Your")
                        .font(.system(size: 34, weight: .black))
                        .tracking(-1)
                        .foregroundColor(Theme.Colors.textPrimary)
                    Text("Full Potential")
                        .font(.system(size: 52, weight: .black))
                        .tracking(-1)
                        .foregroundColor(Theme.Colors.textPrimary)
                }
                .padding(.bottom, 12)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 20)
                .animation(.easeOut(duration: 0.8).delay(0.3), value: appeared)

                Text("Get your attraction rating, daily routine & more to ascend in \(Text("30 days").foregroundColor(Theme.Colors.accent))")
                    .foregroundColor(Theme.Colors.textSecondary)
                    .font(.system(size: 16))
                    .lineSpacing(4)
                    .padding(.bottom, 24)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 20)
                    .animation(.easeOut(duration: 0.8).delay(0.5), value: appeared)

                OnboardingPrimaryButton("Get Started", action: onNext)
                    .overlay(
                        ShimmerOverlay()
                            .cornerRadius(Theme.Radius.button)
                    )
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.8).delay(0.7), value: appeared)

                Text("Join 50,000+ men already ascending")
                    .font(.system(size: 13))
                    .foregroundColor(Theme.Colors.textTertiary)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                    .padding(.top, 12)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.8).delay(0.9), value: appeared)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 40)
        }
        .ignoresSafeArea()
        .onAppear {
            appeared = true
        }
    }
}

#Preview {
    WelcomeView(onNext: {})
}
