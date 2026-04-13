import SwiftUI

struct QuizRatingView: View {
    @Bindable var vm: OnboardingViewModel
    let onNext: () -> Void
    let onBack: () -> Void

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            AnimatedGoldSpheres()

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Button(action: onBack) {
                        Text("←")
                            .font(.system(size: 20))
                            .foregroundColor(Theme.Colors.textPrimary)
                    }
                    Spacer()
                    Text("3 of 3")
                        .font(.system(size: 13))
                        .foregroundColor(Theme.Colors.textTertiary)
                }
                .padding(.bottom, 16)

                OnboardingProgressBar(percent: 100)
                    .padding(.bottom, 32)

                Text("HONEST ASSESSMENT")
                    .font(.system(size: 12, weight: .medium))
                    .tracking(2)
                    .foregroundColor(Theme.Colors.textTertiary)
                    .padding(.bottom, 12)

                Text("How attractive do you currently rate yourself?")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(Theme.Colors.textPrimary)
                    .lineSpacing(4)
                    .padding(.bottom, 10)

                Text("Be honest — this helps us set your baseline score.")
                    .font(.system(size: 15))
                    .foregroundColor(Theme.Colors.textSecondary)
                    .lineSpacing(4)

                Spacer()

                // Large gold rating number
                Text("\(Int(vm.selfRating))")
                    .font(.system(size: 72, weight: .heavy))
                    .foregroundColor(Theme.Colors.accent)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)

                Text("out of 10")
                    .font(.system(size: 16))
                    .foregroundColor(Theme.Colors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 32)

                // Slider
                Slider(value: $vm.selfRating, in: 1...10, step: 1)
                    .tint(Theme.Colors.accent)
                    .padding(.bottom, 8)

                HStack {
                    Text("1")
                        .font(.system(size: 13))
                        .foregroundColor(Theme.Colors.textTertiary)
                    Spacer()
                    Text("10")
                        .font(.system(size: 13))
                        .foregroundColor(Theme.Colors.textTertiary)
                }
                .padding(.bottom, 32)

                OnboardingPrimaryButton("Continue", action: onNext)
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 40)
        }
    }
}
