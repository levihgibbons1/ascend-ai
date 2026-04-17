import SwiftUI

struct DashboardView: View {
    @Environment(DashboardViewModel.self) private var viewModel
    @Binding var selectedTab: Int
    @State private var displayedScore: Int = 0
    @State private var showRescan = false

    var body: some View {
        ZStack(alignment: .top) {
            Theme.Colors.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    header
                        .padding(.horizontal, 20)
                        .padding(.top, 14)
                        .padding(.bottom, 10)

                    if viewModel.isLoading {
                        shimmerPlaceholder
                    } else {
                        cardFeed
                    }
                }
            }
            .refreshable { await viewModel.load() }

            if let error = viewModel.error {
                errorBanner(message: error)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .padding(.top, 8)
            }
        }
        .onAppear {
            if viewModel.hasSeenDashboard && viewModel.currentScore > 0 {
                displayedScore = viewModel.currentScore
            }
        }
        .task { await viewModel.load() }
        .sheet(isPresented: $showRescan) {
            RescanView {
                showRescan = false
                Task { await viewModel.load() }
            }
        }
        .onChange(of: viewModel.currentScore) { _, newScore in
            animateScore(to: newScore)
        }
    }

    private var header: some View {
        HStack {
            Text("Ascend.")
                .font(Theme.Typography.headingLarge())
                .fontWeight(.heavy)
                .foregroundColor(Theme.Colors.textPrimary)
            Spacer()
            Text(Date(), format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
            Button {
                selectedTab = 2
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 18, weight: .regular))
                    .foregroundColor(Theme.Colors.textTertiary)
            }
            .padding(.leading, 12)
        }
    }

    private var cardFeed: some View {
        VStack(spacing: 10) {
            sectionLabel("Score")
            ScoreCardView(
                score: displayedScore,
                delta: viewModel.scoreDelta,
                avgScore: viewModel.avgScore
            )

            sectionLabel("Streak")
            StreakCardView(
                streak: viewModel.streak,
                dotStates: viewModel.weekDotStates
            )

            sectionLabel("Today's Routine")
            TasksCardView(
                tasks: viewModel.tasks,
                onToggle: { task in await viewModel.toggleTask(task) }
            )

            HStack(spacing: 10) {
                SparklineView(scores: viewModel.scoreHistory.map { $0.score })
                NextAnalysisCardView(
                    daysSinceLastAnalysis: viewModel.daysSinceLastAnalysis,
                    onTap: { showRescan = true }
                )
            }
            .frame(height: 130)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    private var shimmerPlaceholder: some View {
        VStack(spacing: 10) {
            ForEach(0..<4, id: \.self) { _ in
                RoundedRectangle(cornerRadius: Theme.Radius.card)
                    .fill(Theme.Colors.surface)
                    .frame(height: 90)
                    .overlay(ShimmerOverlay())
            }
        }
        .padding(.horizontal, 16)
    }

    private func sectionLabel(_ text: String) -> some View {
        HStack {
            Text(text.uppercased())
                .font(Theme.Typography.caption())
                .fontWeight(.semibold)
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(1.8)
            Spacer()
        }
        .padding(.horizontal, 4)
        .padding(.top, 8)
        .padding(.bottom, 7)
    }

    private func errorBanner(message: String) -> some View {
        Text(message)
            .font(Theme.Typography.caption())
            .foregroundColor(Theme.Colors.textPrimary)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Theme.Colors.error.opacity(0.85))
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.small))
            .padding(.horizontal, 20)
    }

    private func animateScore(to target: Int) {
        if viewModel.hasSeenDashboard {
            displayedScore = target
            return
        }
        displayedScore = 0
        withAnimation(.spring(duration: 0.6)) {
            displayedScore = target
        }
        viewModel.markDashboardSeen()
    }
}

#Preview {
    let vm = DashboardViewModel()
    vm.scoreHistory = [
        Analysis(id: UUID(), userId: UUID(), score: 74,
                 feedback: AnalysisFeedback(score: 74, strengths: [], improvements: [], summary: "", tasks: []),
                 imageUrl: "", createdAt: Date()),
        Analysis(id: UUID(), userId: UUID(), score: 71,
                 feedback: AnalysisFeedback(score: 71, strengths: [], improvements: [], summary: "", tasks: []),
                 imageUrl: "", createdAt: Calendar.current.date(byAdding: .day, value: -7, to: Date())!)
    ]
    vm.streak = 12
    vm.tasks = [
        AscendTask(id: UUID(), userId: UUID(), category: "Skincare", title: "Apply SPF 50 moisturizer", completed: true, date: Date()),
        AscendTask(id: UUID(), userId: UUID(), category: "Skincare", title: "Jade roller — 10 min", completed: false, date: Date()),
        AscendTask(id: UUID(), userId: UUID(), category: "Jawline", title: "Gua sha jaw protocol", completed: false, date: Date())
    ]
    vm.weekTaskHistory = []
    return DashboardView(selectedTab: .constant(0))
        .environment(vm)
}
