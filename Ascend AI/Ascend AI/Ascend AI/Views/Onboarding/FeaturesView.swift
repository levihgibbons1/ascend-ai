import SwiftUI

struct FeaturesView: View {
    let onNext: () -> Void

    private let features: [(icon: String, title: String, subtitle: String)] = [
        (
            "face.smiling.fill",
            "AI Face Analysis",
            "Upload a selfie and get your detailed attractiveness score and breakdown"
        ),
        (
            "list.bullet.clipboard.fill",
            "Daily Routine",
            "Personalized tasks for skin, hair, jaw, style and fitness — with streak tracking"
        ),
        (
            "chart.line.uptrend.xyaxis",
            "Track Your Glow Up",
            "Weekly progress photos and score tracking to see your real improvement over time"
        )
    ]

    @State private var appeared = false

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            AnimatedGoldSpheres()

            VStack(spacing: 0) {
                // Sparkles icon with ambient glow
                ZStack {
                    Ellipse()
                        .fill(Theme.Colors.accent.opacity(0.18))
                        .frame(width: 90, height: 90)
                        .blur(radius: 24)
                    Image(systemName: "sparkles")
                        .font(.system(size: 44, weight: .semibold))
                        .foregroundColor(Theme.Colors.accent)
                }
                .padding(.bottom, 18)

                Text("Your Personal Ascension Plan")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(Theme.Colors.textPrimary)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 10)

                Text("Everything you need to become your most attractive self.")
                    .font(.system(size: 15))
                    .foregroundColor(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.bottom, 32)

                VStack(spacing: 12) {
                    ForEach(Array(features.enumerated()), id: \.offset) { index, feature in
                        HStack(spacing: 16) {
                            Image(systemName: feature.icon)
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundColor(Theme.Colors.accent)
                                .frame(width: 36)

                            VStack(alignment: .leading, spacing: 4) {
                                Text(feature.title)
                                    .font(.system(size: 17, weight: .bold))
                                    .foregroundColor(Theme.Colors.textPrimary)
                                Text(feature.subtitle)
                                    .font(.system(size: 14))
                                    .foregroundColor(Theme.Colors.textSecondary)
                                    .lineSpacing(3)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(20)
                        .background(Theme.Colors.surface)
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Theme.Colors.accent, lineWidth: 1)
                        )
                        .offset(y: appeared ? 0 : 30)
                        .opacity(appeared ? 1 : 0)
                        .animation(
                            .easeOut(duration: 0.5).delay(Double(index) * 0.15),
                            value: appeared
                        )
                    }
                }
                .padding(.bottom, 32)

                OnboardingPrimaryButton("Continue", action: onNext)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.5).delay(0.5), value: appeared)
            }
            .padding(.horizontal, 24)
            .padding(.top, 60)
            .padding(.bottom, 40)
        }
        .onAppear {
            appeared = true
        }
    }
}
