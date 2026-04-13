import SwiftUI

struct AnalysisRevealView: View {
    @Bindable var analysisVm: AnalysisViewModel
    let onNext: () -> Void
    var onBack: (() -> Void)? = nil

    @State private var displayScore: Int = 0
    @State private var contentVisible: Bool = false
    @State private var scoreTimer: Timer? = nil

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            AnimatedGoldSpheres()

            if analysisVm.isLoading {
                loadingView
            } else if let feedback = analysisVm.feedback {
                resultView(feedback: feedback)
            } else {
                errorView
            }
        }
    }

    private var loadingView: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()
            ProgressView()
                .tint(Theme.Colors.accent)
                .scaleEffect(1.5)
            Text("Analyzing your face…")
                .font(Theme.Typography.bodyMedium())
                .foregroundColor(Theme.Colors.textSecondary)
            Spacer()
        }
    }

    private var errorView: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()
            Text("Analysis failed")
                .font(Theme.Typography.headingMedium())
                .foregroundColor(Theme.Colors.textPrimary)
            Text(analysisVm.error ?? "Please check your connection and try again.")
                .font(Theme.Typography.bodyMedium())
                .foregroundColor(Theme.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Theme.Spacing.xl)
            Button("Try Again") {
                Task { await analysisVm.retry() }
            }
            .font(Theme.Typography.bodyMedium())
            .fontWeight(.semibold)
            .foregroundColor(Theme.Colors.accent)
            if let onBack {
                Button("Go Back") { onBack() }
                    .font(Theme.Typography.bodySmall())
                    .foregroundColor(Theme.Colors.textTertiary)
            }
            Spacer()
        }
    }

    private func resultView(feedback: AnalysisFeedback) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                scoreSection(score: feedback.score)
                    .padding(.bottom, Theme.Spacing.xl)

                Divider()
                    .background(Theme.Colors.divider)
                    .padding(.bottom, Theme.Spacing.xl)

                strengthsSection(strengths: feedback.strengths)
                    .padding(.bottom, Theme.Spacing.xl)

                improvementsSection(improvements: feedback.improvements)
                    .padding(.bottom, Theme.Spacing.xl)

                summarySection(summary: feedback.summary)
                    .padding(.bottom, Theme.Spacing.xxxl)

                buildButton
                    .padding(.bottom, Theme.Spacing.xl)
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.top, Theme.Spacing.xl)
            .opacity(contentVisible ? 1 : 0)
        }
        .onAppear {
            withAnimation(.easeIn(duration: 0.4)) { contentVisible = true }
            startCounter(to: feedback.score)
        }
        .onDisappear {
            scoreTimer?.invalidate()
            scoreTimer = nil
        }
        .onChange(of: analysisVm.routineReady) { _, ready in
            if ready { onNext() }
        }
    }

    private func scoreSection(score: Int) -> some View {
        VStack(spacing: Theme.Spacing.sm) {
            Text("YOUR SCORE")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(2)
                .frame(maxWidth: .infinity, alignment: .center)

            Text("\(displayScore)")
                .font(.system(size: 80, weight: .heavy))
                .foregroundColor(Theme.Colors.accent)
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .center)

            Text(tierLabel(for: score))
                .font(Theme.Typography.caption())
                .fontWeight(.semibold)
                .foregroundColor(.black)
                .kerning(1.5)
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.vertical, Theme.Spacing.xs)
                .background(Theme.Colors.accent)
                .clipShape(Capsule())
                .frame(maxWidth: .infinity, alignment: .center)

            Text("out of 100")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
                .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    private func strengthsSection(strengths: [String]) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("STRENGTHS")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(2)
                .padding(.bottom, Theme.Spacing.xs)

            ForEach(strengths, id: \.self) { strength in
                HStack(alignment: .top, spacing: Theme.Spacing.sm) {
                    Text("✓")
                        .font(Theme.Typography.bodySmall())
                        .foregroundColor(Theme.Colors.success)
                    Text(strength)
                        .font(Theme.Typography.bodySmall())
                        .foregroundColor(Theme.Colors.textPrimary)
                }
            }
        }
    }

    private func improvementsSection(improvements: [ImprovementCategory]) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("AREAS TO DEVELOP")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(2)

            ForEach(improvements, id: \.category) { cat in
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text(cat.category.uppercased())
                        .font(Theme.Typography.caption())
                        .fontWeight(.semibold)
                        .foregroundColor(Theme.Colors.accentDim)
                        .kerning(1)

                    ForEach(cat.items, id: \.self) { item in
                        HStack(alignment: .top, spacing: Theme.Spacing.sm) {
                            Text("→")
                                .font(Theme.Typography.caption())
                                .foregroundColor(Theme.Colors.textTertiary)
                            Text(item)
                                .font(Theme.Typography.bodySmall())
                                .foregroundColor(Theme.Colors.textSecondary)
                        }
                    }
                }
            }
        }
    }

    private func summarySection(summary: String) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("COACH NOTES")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(2)

            Text(summary)
                .font(Theme.Typography.bodyMedium())
                .foregroundColor(Theme.Colors.textSecondary)
                .lineSpacing(4)
        }
    }

    private var buildButton: some View {
        Button {
            Task { await analysisVm.buildRoutine() }
        } label: {
            HStack(spacing: Theme.Spacing.sm) {
                if analysisVm.isRoutineLoading {
                    ProgressView()
                        .tint(.black)
                        .scaleEffect(0.85)
                } else {
                    Text("Build My Routine →")
                        .font(Theme.Typography.bodyMedium())
                        .fontWeight(.semibold)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Spacing.md)
            .background(Theme.Colors.accent)
            .foregroundColor(.black)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.button))
        }
        .disabled(analysisVm.isRoutineLoading)
    }

    private func tierLabel(for score: Int) -> String {
        switch score {
        case 90...100: return "ELITE"
        case 75..<90:  return "STRONG"
        case 60..<75:  return "ABOVE AVERAGE"
        case 40..<60:  return "DEVELOPING"
        default:       return "FOUNDATION"
        }
    }

    private func startCounter(to target: Int) {
        scoreTimer?.invalidate()
        let steps = min(target, 50)
        let interval: Double = 1.5 / Double(steps)
        var step = 0
        scoreTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in
            step += 1
            self.displayScore = Int(Double(target) * Double(step) / Double(steps))
            if step >= steps {
                self.displayScore = target
                self.scoreTimer?.invalidate()
                self.scoreTimer = nil
            }
        }
    }
}
