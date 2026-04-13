import SwiftUI

struct PainFirstImpressionsView: View {
    let onNext: () -> Void
    let onBack: () -> Void

    @State private var bigStat: Int = 0
    @State private var leftStat: Int = 0
    @State private var rightStat: Int = 0

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            AnimatedGoldSpheres()

            VStack(spacing: 0) {
                Button(action: onBack) {
                    Text("←")
                        .font(.system(size: 20))
                        .foregroundColor(Theme.Colors.textPrimary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 24)

                Spacer()

                Text("\(bigStat)%")
                    .font(.system(size: 72, weight: .heavy))
                    .foregroundColor(Theme.Colors.accent)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .contentTransition(.numericText())

                Text("of a first impression is based on appearance alone")
                    .font(.system(size: 16))
                    .foregroundColor(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 8)
                    .padding(.top, 8)
                    .padding(.bottom, 28)

                Rectangle()
                    .fill(Theme.Colors.divider)
                    .frame(height: 1)
                    .padding(.bottom, 28)

                HStack(alignment: .top, spacing: 0) {
                    VStack(spacing: 6) {
                        Text("\(leftStat)ms")
                            .font(.system(size: 36, weight: .bold))
                            .foregroundColor(Theme.Colors.accent)
                            .contentTransition(.numericText())
                        Text("to judge\nattractiveness")
                            .font(.system(size: 13))
                            .foregroundColor(Theme.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                            .lineSpacing(3)
                    }
                    .frame(maxWidth: .infinity)

                    Rectangle()
                        .fill(Theme.Colors.divider)
                        .frame(width: 1, height: 60)

                    VStack(spacing: 6) {
                        Text("\(rightStat)sec")
                            .font(.system(size: 36, weight: .bold))
                            .foregroundColor(Theme.Colors.accent)
                            .contentTransition(.numericText())
                        Text("to form a full\nfirst impression")
                            .font(.system(size: 13))
                            .foregroundColor(Theme.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                            .lineSpacing(3)
                    }
                    .frame(maxWidth: .infinity)
                }

                Spacer()

                Text("You're Being Judged Instantly")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(Theme.Colors.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 12)

                Text("Before you speak a single word, your appearance has already made the decision for you.")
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
        .onAppear {
            Task {
                for i in 0...55 {
                    try? await Task.sleep(nanoseconds: 18_000_000)
                    await MainActor.run {
                        withAnimation(.easeOut(duration: 0.05)) { bigStat = i }
                    }
                }
            }
            Task {
                try? await Task.sleep(nanoseconds: 300_000_000)
                for i in 0...27 {
                    try? await Task.sleep(nanoseconds: 25_000_000)
                    await MainActor.run {
                        withAnimation(.easeOut(duration: 0.05)) { leftStat = i }
                    }
                }
            }
            Task {
                try? await Task.sleep(nanoseconds: 500_000_000)
                for i in 0...3 {
                    try? await Task.sleep(nanoseconds: 160_000_000)
                    await MainActor.run {
                        withAnimation(.easeOut(duration: 0.1)) { rightStat = i }
                    }
                }
            }
        }
    }
}
