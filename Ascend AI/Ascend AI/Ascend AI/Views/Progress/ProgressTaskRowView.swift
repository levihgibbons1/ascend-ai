import SwiftUI

struct ProgressTaskRowView: View {
    let task: AscendTask
    let onInfoTap: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            checkmark
            taskBody
            infoButton
        }
        .padding(.vertical, 11)
        .padding(.horizontal, 16)
    }

    private var checkmark: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5)
                .fill(task.completed ? Theme.Colors.accent : Color.clear)
                .frame(width: 17, height: 17)
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .strokeBorder(
                            task.completed ? Theme.Colors.accent : Theme.Colors.border,
                            lineWidth: 1.5
                        )
                )
            if task.completed {
                Image(systemName: "checkmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(Theme.Colors.background)
            }
        }
        .padding(.top, 1)
    }

    private var taskBody: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(task.title)
                .font(Theme.Typography.bodySmall())
                .fontWeight(.medium)
                .foregroundColor(task.completed ? Theme.Colors.textTertiary : Theme.Colors.textPrimary)
                .strikethrough(task.completed, color: Theme.Colors.textTertiary)
            Text("\(task.category.uppercased()) · \(task.slot.uppercased())")
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(0.3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var infoButton: some View {
        Button(action: onInfoTap) {
            ZStack {
                Circle()
                    .strokeBorder(Theme.Colors.border, lineWidth: 1)
                    .frame(width: 17, height: 17)
                Image(systemName: "info")
                    .font(.system(size: 8, weight: .medium))
                    .foregroundColor(Theme.Colors.textTertiary)
            }
        }
        .padding(.top, 1)
    }
}
