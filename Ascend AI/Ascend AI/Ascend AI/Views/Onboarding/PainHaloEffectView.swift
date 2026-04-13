import SwiftUI

struct PainHaloEffectView: View {
    let onNext: () -> Void
    let onBack: () -> Void

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            AnimatedGoldOrbs()

            VStack(spacing: 0) {
                Button(action: onBack) {
                    Text("←")
                        .font(.system(size: 20))
                        .foregroundColor(Theme.Colors.textPrimary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 20)

                Text("THE HALO EFFECT")
                    .font(.system(size: 18, weight: .bold))
                    .tracking(1)
                    .foregroundColor(Theme.Colors.textPrimary)
                    .padding(.bottom, 12)

                Text("A cognitive bias where we subconsciously assume someone's positive qualities based on their physical attractiveness")
                    .font(.system(size: 13))
                    .foregroundColor(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.bottom, 32)

                HStack(alignment: .top, spacing: 24) {
                    VStack(alignment: .center, spacing: 0) {
                        ZStack {
                            Circle()
                                .stroke(Theme.Colors.textPrimary, lineWidth: 2)
                                .frame(width: 72, height: 72)
                            Ellipse()
                                .stroke(Theme.Colors.accent, lineWidth: 2)
                                .frame(width: 56, height: 8)
                                .offset(y: -42)
                            Text("😊")
                                .font(.system(size: 28))
                        }
                        .padding(.bottom, 16)

                        ForEach(["intelligent", "kind", "rich"], id: \.self) { trait in
                            HStack(spacing: 8) {
                                Text("✓")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(Theme.Colors.accent)
                                Text(trait)
                                    .font(.system(size: 15))
                                    .foregroundColor(Theme.Colors.textPrimary)
                                Spacer()
                            }
                            .padding(.bottom, 10)
                        }
                    }
                    .frame(maxWidth: .infinity)

                    VStack(alignment: .center, spacing: 0) {
                        ZStack {
                            Circle()
                                .stroke(Theme.Colors.textTertiary, lineWidth: 2)
                                .frame(width: 72, height: 72)
                            Text("〃〃")
                                .font(.system(size: 14))
                                .foregroundColor(Theme.Colors.textTertiary)
                                .offset(y: -44)
                            Text("😕")
                                .font(.system(size: 28))
                        }
                        .padding(.bottom, 16)

                        ForEach(["intelligent", "kind", "rich"], id: \.self) { trait in
                            HStack(spacing: 8) {
                                Text("✗")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(Theme.Colors.textTertiary)
                                Text(trait)
                                    .font(.system(size: 15))
                                    .foregroundColor(Theme.Colors.textTertiary)
                                Spacer()
                            }
                            .padding(.bottom, 10)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }

                Spacer()

                Text("Perception Is Everything")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(Theme.Colors.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 12)

                Text("It's not shallow, it's human nature. The Halo Effect states that you are treated and judged in vastly different ways depending on your looks.")
                    .font(.system(size: 15))
                    .foregroundColor(Theme.Colors.textSecondary)
                    .lineSpacing(4)
                    .padding(.bottom, 20)

                OnboardingPrimaryButton("Next", action: onNext)
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 40)
        }
    }
}
