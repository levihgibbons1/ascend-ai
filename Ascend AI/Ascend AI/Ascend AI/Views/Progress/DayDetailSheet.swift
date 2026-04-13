import SwiftUI

struct DayDetailSheet: View {
    let date: Date
    let tasks: [AscendTask]

    private var dateTitle: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "EEEE, MMM d"
        return fmt.string(from: date)
    }

    private var completedCount: Int { tasks.filter { $0.completed }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text(dateTitle)
                    .font(Theme.Typography.headingMedium())
                    .fontWeight(.bold)
                    .foregroundColor(Theme.Colors.textPrimary)
                Text("\(completedCount) of \(tasks.count) tasks completed")
                    .font(Theme.Typography.caption())
                    .foregroundColor(Theme.Colors.textTertiary)
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 16)

            if tasks.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "calendar.badge.minus")
                        .font(.system(size: 32, weight: .light))
                        .foregroundColor(Theme.Colors.textTertiary)
                    Text("No tasks recorded for this day.")
                        .font(Theme.Typography.bodySmall())
                        .foregroundColor(Theme.Colors.textTertiary)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(tasks.enumerated()), id: \.element.id) { index, task in
                            readOnlyTaskRow(task: task)
                            if index < tasks.count - 1 {
                                Rectangle()
                                    .fill(Theme.Colors.divider)
                                    .frame(height: 0.5)
                                    .padding(.horizontal, 24)
                            }
                        }
                    }
                    .background(Theme.Colors.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
                    .padding(.horizontal, 16)
                }
            }

            Spacer()
        }
        .background(Theme.Colors.background.ignoresSafeArea())
    }

    private func readOnlyTaskRow(task: AscendTask) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 5)
                    .fill(task.completed ? Theme.Colors.accent : Color.clear)
                    .frame(width: 17, height: 17)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .strokeBorder(task.completed ? Theme.Colors.accent : Theme.Colors.border, lineWidth: 1.5)
                    )
                if task.completed {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(Theme.Colors.background)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(Theme.Typography.bodySmall())
                    .fontWeight(.medium)
                    .foregroundColor(task.completed ? Theme.Colors.textTertiary : Theme.Colors.textPrimary)
                    .strikethrough(task.completed, color: Theme.Colors.textTertiary)
                Text(task.category.uppercased())
                    .font(.system(size: 9, weight: .medium))
                    .foregroundColor(Theme.Colors.textTertiary)
                    .kerning(0.3)
            }
            Spacer()
        }
        .padding(.vertical, 11)
        .padding(.horizontal, 24)
    }
}

#Preview {
    DayDetailSheet(
        date: Date(),
        tasks: [
            AscendTask(id: UUID(), userId: UUID(), category: "Skincare", title: "Apply SPF 50 moisturizer", completed: true, date: Date(), slot: "morning"),
            AscendTask(id: UUID(), userId: UUID(), category: "Jawline", title: "Gua sha jaw protocol", completed: false, date: Date(), slot: "morning"),
        ]
    )
}
