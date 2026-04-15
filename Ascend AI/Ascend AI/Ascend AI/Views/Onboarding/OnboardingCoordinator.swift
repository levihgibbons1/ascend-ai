import SwiftUI

struct OnboardingCoordinator: View {
    @State private var step: Int = 1
    @State private var vm = OnboardingViewModel()
    @State private var analysisVm = AnalysisViewModel()
    @State private var goingForward = true
    @AppStorage("onboardingComplete") private var onboardingComplete = false

    var body: some View {
        ZStack {
            currentView
                .id(step)
                .transition(.asymmetric(
                    insertion: .move(edge: goingForward ? .trailing : .leading),
                    removal: .move(edge: goingForward ? .leading : .trailing)
                ))
        }
        .animation(.easeInOut(duration: 0.3), value: step)
    }

    @ViewBuilder
    private var currentView: some View {
        switch step {
        case 1:
            WelcomeView(onNext: next)
        case 2:
            QuizStruggleView(vm: vm, onNext: next, onBack: back)
        case 3:
            QuizGoalView(vm: vm, onNext: next, onBack: back)
        case 4:
            QuizRatingView(vm: vm, onNext: next, onBack: back)
        case 5:
            PainLooksGapView(onNext: next, onBack: back)
        case 6:
            PainFirstImpressionsView(onNext: next, onBack: back)
        case 7:
            PainAttractionInequalityView(onNext: next, onBack: back)
        case 8:
            FeaturesView(onNext: next)
        case 9:
            PlanPreviewView(onNext: next)
        case 10:
            PaywallView(onComplete: next)
        case 11:
            SelfieUploadView(vm: vm, analysisVm: analysisVm, onNext: next, onBack: back)
        case 12:
            AnalysisRevealView(analysisVm: analysisVm, onNext: next, onBack: back)
        case 13:
            NotificationPermissionView(onNext: complete)
        default:
            WelcomeView(onNext: next)
        }
    }

    private func next() {
        goingForward = true
        withAnimation(.easeInOut(duration: 0.3)) {
            step = min(step + 1, 13)
        }
    }

    private func back() {
        goingForward = false
        withAnimation(.easeInOut(duration: 0.3)) {
            step = max(step - 1, 1)
        }
    }

    private func complete() {
        onboardingComplete = true
    }
}
