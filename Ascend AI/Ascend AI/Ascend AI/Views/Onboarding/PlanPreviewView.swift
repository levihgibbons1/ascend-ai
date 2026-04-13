import SwiftUI

struct PlanPreviewView: View {
    let onNext: () -> Void

    @State private var lockScale: CGFloat = 0.5
    @State private var lockOpacity: Double = 0

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            AnimatedGoldSpheres()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("YOUR PERSONALIZED PLAN")
                        .font(.system(size: 12, weight: .medium))
                        .tracking(2)
                        .foregroundColor(Theme.Colors.accent)
                        .padding(.bottom, 16)

                    Text("Your 30-Day Ascension Plan Is Ready")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(Theme.Colors.textPrimary)
                        .lineSpacing(4)
                        .padding(.bottom, 10)

                    Text("Based on your responses, we've built a custom plan targeting your specific areas.")
                        .font(.system(size: 15))
                        .foregroundColor(Theme.Colors.textSecondary)
                        .lineSpacing(4)
                        .padding(.bottom, 24)

                    // Plan card — top visible, bottom fades into blur + lock
                    ZStack(alignment: .bottom) {
                        // Full plan content
                        VStack(alignment: .leading, spacing: 0) {
                            Text("YOUR 30-DAY PLAN")
                                .font(.system(size: 11, weight: .bold))
                                .tracking(2)
                                .foregroundColor(Theme.Colors.accent)
                                .padding(.bottom, 14)

                            // DAY 1 — fully visible
                            Text("DAY 1")
                                .font(.system(size: 11, weight: .bold))
                                .tracking(1.5)
                                .foregroundColor(Theme.Colors.accent)
                                .padding(.bottom, 10)

                            planRow("Morning: Cleanser + SPF moisturizer")
                            planRow("Evening: Retinol + jawline exercises (20 reps)")
                            planRow("Style: Research haircut references")

                            Rectangle()
                                .fill(Theme.Colors.divider)
                                .frame(height: 1)
                                .padding(.vertical, 14)

                            // DAY 2 — starts to fade
                            Text("DAY 2")
                                .font(.system(size: 11, weight: .bold))
                                .tracking(1.5)
                                .foregroundColor(Theme.Colors.accent)
                                .padding(.bottom, 10)

                            planRow("Skin: Start 3-step routine twice daily")
                            planRow("Grooming: Book barber appointment")
                            planRow("Fitness: 3x jaw + neck resistance training")
                            planRow("Style: Audit wardrobe, identify gaps")

                            Rectangle()
                                .fill(Theme.Colors.divider)
                                .frame(height: 1)
                                .padding(.vertical, 14)

                            Text("DAY 3–7")
                                .font(.system(size: 11, weight: .bold))
                                .tracking(1.5)
                                .foregroundColor(Theme.Colors.accent)
                                .padding(.bottom, 10)

                            planRow("Consistency check — review all habits")
                            planRow("Progress photo — compare to Day 1")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(20)
                        .background(Theme.Colors.surface)
                        .cornerRadius(16)
                        // Gradient mask: top 40% fully visible, fades out below
                        .mask(
                            LinearGradient(
                                stops: [
                                    .init(color: .black, location: 0),
                                    .init(color: .black, location: 0.40),
                                    .init(color: .black.opacity(0.3), location: 0.60),
                                    .init(color: .clear, location: 0.78),
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                        // Blurred bottom layer — shown only in the faded region
                        VStack(alignment: .leading, spacing: 0) {
                            Spacer().frame(height: 160)
                            Rectangle()
                                .fill(Theme.Colors.surface)
                                .blur(radius: 8)
                        }
                        .frame(maxWidth: .infinity)
                        .cornerRadius(16)
                        .allowsHitTesting(false)

                        // Lock overlay centered in lower portion
                        VStack(spacing: 10) {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundColor(Theme.Colors.accent)
                                .scaleEffect(lockScale)
                                .opacity(lockOpacity)
                            Text("Unlock Full Plan")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(Theme.Colors.textPrimary)
                                .opacity(lockOpacity)
                        }
                        .padding(.bottom, 28)
                    }
                    .padding(.bottom, 24)

                    // Stat pills
                    HStack(spacing: 8) {
                        Spacer()
                        ForEach(["30 Days", "Daily Tasks", "AI Coached"], id: \.self) { pill in
                            Text(pill)
                                .font(.system(size: 12))
                                .foregroundColor(Theme.Colors.accent)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                                .background(Theme.Colors.surfaceElevated)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(Theme.Colors.accent, lineWidth: 1))
                        }
                        Spacer()
                    }
                    .padding(.bottom, 24)

                    OnboardingPrimaryButton("Unlock My Plan \u{2192}", action: onNext)

                    Text("Start your 3-day free trial")
                        .font(.system(size: 13))
                        .foregroundColor(Theme.Colors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                        .padding(.top, 10)
                }
                .padding(.horizontal, 24)
                .padding(.top, 60)
                .padding(.bottom, 40)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6).delay(0.5)) {
                lockScale = 1.0
                lockOpacity = 1.0
            }
        }
    }

    @ViewBuilder
    private func planRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("\u{2022}")
                .font(.system(size: 13))
                .foregroundColor(Theme.Colors.accent)
            Text(text)
                .font(.system(size: 13))
                .foregroundColor(Theme.Colors.textSecondary)
                .lineSpacing(3)
        }
        .padding(.bottom, 6)
    }
}
