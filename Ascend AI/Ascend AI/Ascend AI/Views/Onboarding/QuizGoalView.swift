import SwiftUI

private let goalOptions = [
    "Attract More Women",
    "Build Confidence",
    "Career & Social Status",
    "Overall Self-Improvement"
]

struct QuizGoalView: View {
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
                    Text("2 of 3")
                        .font(.system(size: 13))
                        .foregroundColor(Theme.Colors.textTertiary)
                }
                .padding(.bottom, 16)

                OnboardingProgressBar(percent: 66)
                    .padding(.bottom, 32)

                Text("YOUR GOALS")
                    .font(.system(size: 12, weight: .medium))
                    .tracking(2)
                    .foregroundColor(Theme.Colors.textTertiary)
                    .padding(.bottom, 12)

                Text("What's your primary goal?")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(Theme.Colors.textPrimary)
                    .padding(.bottom, 10)

                Text("Select all that apply — your plan will reflect every goal.")
                    .font(.system(size: 15))
                    .foregroundColor(Theme.Colors.textSecondary)
                    .lineSpacing(4)
                    .padding(.bottom, 28)

                ForEach(goalOptions, id: \.self) { option in
                    OnboardingQuizOption(
                        title: option,
                        isSelected: vm.primaryGoals.contains(option)
                    ) {
                        if vm.primaryGoals.contains(option) {
                            vm.primaryGoals.remove(option)
                        } else {
                            vm.primaryGoals.insert(option)
                        }
                    }
                    .padding(.bottom, 10)
                }

                Spacer()

                OnboardingPrimaryButton("Continue") {
                    if !vm.primaryGoals.isEmpty { onNext() }
                }
                .opacity(vm.primaryGoals.isEmpty ? 0.5 : 1)
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 40)
        }
    }
}
