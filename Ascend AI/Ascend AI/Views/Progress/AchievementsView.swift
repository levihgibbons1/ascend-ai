import SwiftUI

struct AchievementsView: View {
    let earned: [Achievement]
    let locked: [Achievement]

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            earnedSection
            if !locked.isEmpty {
                lockedSection
            }
        }
    }

    private var earnedSection: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(earned) { badge in
                EarnedBadgeTile(badge: badge)
            }
        }
    }

    private var lockedSection: some View {
        VStack(spacing: 0) {
            ForEach(Array(locked.enumerated()), id: \.element.id) { index, badge in
                LockedBadgeRow(badge: badge)
                if index < locked.count - 1 {
                    Rectangle()
                        .fill(Color.white.opacity(0.03))
                        .frame(height: 0.5)
                }
            }
        }
        .padding(.top, 4)
    }
}

private struct EarnedBadgeTile: View {
    let badge: Achievement
    @State private var showDetail = false

    var body: some View {
        Button(action: { showDetail = true }) {
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(hex: "2a2200"))
                        .frame(width: 40, height: 40)
                    Image(systemName: badge.systemImage)
                        .font(.system(size: 20, weight: .regular))
                        .foregroundColor(Theme.Colors.accent)
                }
                Text(badge.title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Theme.Colors.accent)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 13)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .background(Color(hex: "1e1e1e"))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .sheet(isPresented: $showDetail) {
            AchievementDetailSheet(badge: badge)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }
}

private struct LockedBadgeRow: View {
    let badge: Achievement

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 7)
                    .fill(Color(hex: "181818"))
                    .frame(width: 26, height: 26)
                Image(systemName: badge.systemImage)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundColor(Theme.Colors.textTertiary)
            }
            .opacity(0.4)

            Text(badge.title)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(Color(hex: "383838"))

            Spacer()

            Image(systemName: "lock")
                .font(.system(size: 11, weight: .regular))
                .foregroundColor(Theme.Colors.textTertiary)
                .opacity(0.2)
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 4)
    }
}

private struct AchievementDetailSheet: View {
    let badge: Achievement

    private var earnedDateLabel: String {
        guard let d = badge.earnedDate else { return "" }
        let fmt = DateFormatter()
        fmt.dateFormat = "MMMM d, yyyy"
        return fmt.string(from: d)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(hex: "2a2200"))
                        .frame(width: 56, height: 56)
                    Image(systemName: badge.systemImage)
                        .font(.system(size: 28, weight: .regular))
                        .foregroundColor(Theme.Colors.accent)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(badge.title)
                        .font(Theme.Typography.headingMedium())
                        .fontWeight(.bold)
                        .foregroundColor(Theme.Colors.textPrimary)
                    if let _ = badge.earnedDate {
                        Text("Earned \(earnedDateLabel)")
                            .font(Theme.Typography.caption())
                            .foregroundColor(Theme.Colors.accent)
                    }
                }
            }

            Divider().background(Theme.Colors.divider)

            Text(badge.requirement)
                .font(Theme.Typography.bodySmall())
                .foregroundColor(Theme.Colors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
        }
        .padding(24)
        .background(Theme.Colors.background.ignoresSafeArea())
    }
}

#Preview {
    let earned = [
        Achievement(id: "first_scan", title: "First Scan", systemImage: "person.crop.rectangle", requirement: "Upload your first photo", earnedDate: Date()),
        Achievement(id: "streak_7", title: "7-Day Streak", systemImage: "chart.line.uptrend.xyaxis", requirement: "Stay consistent for 7 days", earnedDate: Date()),
        Achievement(id: "score_70", title: "Score 70+", systemImage: "star", requirement: "Reach a score of 70+", earnedDate: Date()),
        Achievement(id: "perfect_week", title: "Perfect Week", systemImage: "briefcase", requirement: "All tasks every day for a week", earnedDate: Date()),
    ]
    let locked = [
        Achievement(id: "top_tier", title: "Top Tier", systemImage: "trophy", requirement: "Reach a score of 85+"),
        Achievement(id: "streak_30", title: "30-Day Streak", systemImage: "clock", requirement: "Stay consistent for 30 days"),
    ]
    ScrollView {
        AchievementsView(earned: earned, locked: locked)
            .padding()
    }
    .background(Theme.Colors.background)
}
