import SwiftUI

struct TaskTipSheet: View {
    let task: AscendTask

    private var categoryDisplay: String {
        task.category.uppercased() + " · " + task.slot.uppercased()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text(categoryDisplay)
                    .font(Theme.Typography.caption())
                    .foregroundColor(Theme.Colors.accent)
                    .kerning(1.2)
                Text(task.title)
                    .font(Theme.Typography.displaySmall())
                    .fontWeight(.bold)
                    .foregroundColor(Theme.Colors.textPrimary)
            }

            Divider()
                .background(Theme.Colors.divider)

            VStack(alignment: .leading, spacing: 8) {
                Label("What it does", systemImage: "info.circle")
                    .font(Theme.Typography.label())
                    .fontWeight(.semibold)
                    .foregroundColor(Theme.Colors.textSecondary)
                Text(tipBody(for: task))
                    .font(Theme.Typography.bodySmall())
                    .foregroundColor(Theme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 8) {
                Label("When to do it", systemImage: "clock")
                    .font(Theme.Typography.label())
                    .fontWeight(.semibold)
                    .foregroundColor(Theme.Colors.textSecondary)
                Text(task.slot == "morning" ? "Best done in the morning before other skincare or styling steps." : "Best done in the evening as part of your wind-down routine.")
                    .font(Theme.Typography.bodySmall())
                    .foregroundColor(Theme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .padding(24)
        .background(Theme.Colors.background.ignoresSafeArea())
    }

    private func tipBody(for task: AscendTask) -> String {
        "This task targets your \(task.category.lowercased()) routine. Consistent completion compounds over time and directly influences your next analysis score."
    }
}

#Preview {
    TaskTipSheet(task: AscendTask(
        id: UUID(), userId: UUID(),
        category: "Skincare", title: "Apply SPF 50 moisturizer",
        completed: false, date: Date(), slot: "morning"
    ))
}
