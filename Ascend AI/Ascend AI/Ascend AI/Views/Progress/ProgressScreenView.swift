import SwiftUI

struct ProgressScreenView: View {
    @Environment(ProgressViewModel.self) private var viewModel
    @State private var weekOffset: Int = 0
    @State private var selectedDay: Date? = nil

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
                        shimmer
                    } else {
                        feed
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
        .task { await viewModel.load() }
        .sheet(item: $selectedDay.toIdentifiableDate()) { wrapper in
            DayDetailSheet(date: wrapper.date, tasks: viewModel.tasks(for: wrapper.date))
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }

    private var header: some View {
        HStack {
            Text("Progress.")
                .font(Theme.Typography.headingLarge())
                .fontWeight(.heavy)
                .foregroundColor(Theme.Colors.textPrimary)
            Spacer()
            Text(Date(), format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
        }
    }

    private var feed: some View {
        VStack(spacing: 10) {
            sectionLabel("This Week")
            WeeklyStripView(
                weekDays: viewModel.weekDays,
                weekOffset: weekOffset,
                onPrevious: { weekOffset -= 1 },
                onNext: { if weekOffset < 0 { weekOffset += 1 } },
                onDayTap: { selectedDay = $0 }
            )
            .padding(.horizontal, 16)

            Text("Tap any day to review that day's tasks")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary.opacity(0.5))
                .italic()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)

            sectionLabel("Score")
            ProgressScoreCardView(
                currentScore: viewModel.currentScore,
                monthDelta: viewModel.scoreMonthDelta,
                bestScore: viewModel.bestScore,
                bestScoreDate: viewModel.bestScoreDate,
                avgScore: viewModel.avgScore,
                scoreSeries: viewModel.scoreSeries
            )
            .padding(.horizontal, 16)

            HStack {
                sectionLabelView("Routine")
                Spacer()
                RoutineSlotPicker(
                    selectedSlot: viewModel.selectedSlot,
                    onChange: { viewModel.selectedSlot = $0 }
                )
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 7)

            RoutineCardView(
                tasks: viewModel.filteredTasks,
                completedCount: viewModel.filteredTasksCompletedCount,
                selectedSlot: viewModel.selectedSlot,
                onSlotChange: { viewModel.selectedSlot = $0 }
            )
            .padding(.horizontal, 16)

            sectionLabel("Achievements")
            if !viewModel.earnedAchievements.isEmpty {
                Text("EARNED")
                    .font(Theme.Typography.caption())
                    .fontWeight(.semibold)
                    .foregroundColor(Theme.Colors.textTertiary)
                    .kerning(1.2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                AchievementsView(
                    earned: viewModel.earnedAchievements,
                    locked: []
                )
                .padding(.horizontal, 16)

                if !viewModel.lockedAchievements.isEmpty {
                    Text("LOCKED")
                        .font(Theme.Typography.caption())
                        .fontWeight(.semibold)
                        .foregroundColor(Theme.Colors.textTertiary.opacity(0.4))
                        .kerning(1.2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                    AchievementsView(
                        earned: [],
                        locked: viewModel.lockedAchievements
                    )
                    .padding(.horizontal, 16)
                }
            } else {
                Text("Complete your first scan to start earning achievements.")
                    .font(Theme.Typography.bodySmall())
                    .foregroundColor(Theme.Colors.textTertiary)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
            }

            sectionLabel("Activity History")
            HeatmapView(days: viewModel.heatmapData)
                .padding(.horizontal, 16)
        }
        .padding(.bottom, 16)
    }

    private var shimmer: some View {
        VStack(spacing: 10) {
            ForEach(0..<4, id: \.self) { _ in
                RoundedRectangle(cornerRadius: Theme.Radius.card)
                    .fill(Theme.Colors.surfaceElevated)
                    .frame(height: 90)
                    .overlay(ShimmerOverlay())
            }
        }
        .padding(.horizontal, 16)
    }

    private func sectionLabel(_ text: String) -> some View {
        HStack {
            sectionLabelView(text)
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 7)
    }

    private func sectionLabelView(_ text: String) -> some View {
        Text(text.uppercased())
            .font(Theme.Typography.caption())
            .fontWeight(.semibold)
            .foregroundColor(Theme.Colors.textTertiary)
            .kerning(1.8)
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
}

private struct IdentifiableDate: Identifiable {
    let id = UUID()
    let date: Date
}

private extension Binding where Value == Date? {
    func toIdentifiableDate() -> Binding<IdentifiableDate?> {
        Binding<IdentifiableDate?>(
            get: { wrappedValue.map { IdentifiableDate(date: $0) } },
            set: { wrappedValue = $0?.date }
        )
    }
}

#Preview {
    let vm = ProgressViewModel()
    return ProgressScreenView()
        .environment(vm)
}
