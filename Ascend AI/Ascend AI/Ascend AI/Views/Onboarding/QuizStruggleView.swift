import SwiftUI

private let struggleOptions = [
    "Jawline & Facial Structure",
    "Skin & Complexion",
    "Hair & Grooming",
    "Style & Fashion",
    "Body & Fitness"
]

struct QuizStruggleView: View {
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
                    Text("1 of 3")
                        .font(.system(size: 13))
                        .foregroundColor(Theme.Colors.textTertiary)
                }
                .padding(.bottom, 16)

                OnboardingProgressBar(percent: 33)
                    .padding(.bottom, 32)

                Text("PERSONALIZE YOUR PLAN")
                    .font(.system(size: 12, weight: .medium))
                    .tracking(2)
                    .foregroundColor(Theme.Colors.textTertiary)
                    .padding(.bottom, 12)

                Text("What's your biggest struggle?")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(Theme.Colors.textPrimary)
                    .padding(.bottom, 10)

                Text("Select all that apply — we'll target every weak area.")
                    .font(.system(size: 15))
                    .foregroundColor(Theme.Colors.textSecondary)
                    .lineSpacing(4)
                    .padding(.bottom, 28)

                ForEach(struggleOptions, id: \.self) { option in
                    OnboardingQuizOption(
                        title: option,
                        isSelected: vm.selectedStruggles.contains(option)
                    ) {
                        if vm.selectedStruggles.contains(option) {
                            vm.selectedStruggles.remove(option)
                        } else {
                            vm.selectedStruggles.insert(option)
                        }
                    }
                    .padding(.bottom, 10)
                }

                Spacer()

                OnboardingPrimaryButton("Continue") {
                    if !vm.selectedStruggles.isEmpty { onNext() }
                }
                .opacity(vm.selectedStruggles.isEmpty ? 0.5 : 1)
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 40)
        }
    }
}
