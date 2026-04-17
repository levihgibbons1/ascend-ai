import SwiftUI

struct TasksCardView: View {
    let tasks: [AscendTask]
    let onToggle: (AscendTask) async -> Void

    @State private var headerFlash = false
    @State private var hasAppeared = false
    @State private var flashTask: Task<Void, Never>? = nil

    private var completedCount: Int {
        tasks.filter { $0.completed }.count
    }

    private var allComplete: Bool {
        !tasks.isEmpty && completedCount == tasks.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Daily Tasks")
                    .font(Theme.Typography.bodyMedium())
                    .fontWeight(.semibold)
                    .foregroundColor(Theme.Colors.textPrimary)
                Spacer()
                Text("\(completedCount) / \(tasks.count)")
                    .font(Theme.Typography.caption())
                    .fontWeight(.bold)
                    .foregroundColor(Theme.Colors.accent)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(Theme.Colors.accent.opacity(0.08))
                    .clipShape(Capsule())
                    .overlay(Capsule().strokeBorder(Theme.Colors.accent.opacity(0.17), lineWidth: 1))
            }
            .padding(.bottom, 12)

            if tasks.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Your personalized plan is on its way.")
                        .font(Theme.Typography.bodySmall())
                        .fontWeight(.medium)
                        .foregroundColor(Theme.Colors.textSecondary)
                    Text("Complete your first face scan to unlock your daily routine.")
                        .font(Theme.Typography.caption())
                        .foregroundColor(Theme.Colors.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 8)
            } else {
                ForEach(Array(tasks.enumerated()), id: \.element.id) { index, task in
                    TaskRowView(task: task, onToggle: { await onToggle(task) })
                    if index < tasks.count - 1 {
                        Rectangle()
                            .fill(Theme.Colors.divider)
                            .frame(height: 0.5)
                    }
                }
            }
        }
        .padding(18)
        .background(
            allComplete && headerFlash
                ? Theme.Colors.accent.opacity(0.08)
                : Theme.Colors.surface
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(
                    allComplete && headerFlash
                        ? Theme.Colors.accent.opacity(0.3)
                        : Theme.Colors.divider,
                    lineWidth: 1
                )
        )
        .onChange(of: allComplete) { _, complete in
            guard complete, hasAppeared else { return }
            flashTask?.cancel()
            withAnimation(.easeInOut(duration: 0.3)) { headerFlash = true }
            flashTask = Task {
                try? await Task.sleep(for: .seconds(1.2))
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    withAnimation(.easeInOut(duration: 0.4)) { headerFlash = false }
                }
            }
        }
        .onAppear { hasAppeared = true }
    }
}

private struct TaskRowView: View {
    let task: AscendTask
    let onToggle: () async -> Void

    var body: some View {
        HStack(spacing: 12) {
            CheckboxView(isChecked: task.completed)

            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(Theme.Typography.bodySmall())
                    .fontWeight(.medium)
                    .foregroundColor(task.completed ? Theme.Colors.textTertiary : Theme.Colors.textPrimary)
                    .strikethrough(task.completed, color: Theme.Colors.textTertiary)

                Text(task.category.uppercased())
                    .font(Theme.Typography.caption())
                    .foregroundColor(Theme.Colors.textTertiary)
                    .kerning(1)
            }

            Spacer()
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .onTapGesture {
            let generator = UIImpactFeedbackGenerator(style: .medium)
            generator.impactOccurred()
            Task { await onToggle() }
        }
    }
}

private struct CheckboxView: View {
    let isChecked: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7)
                .fill(isChecked ? Theme.Colors.accent : Color.clear)
                .frame(width: 22, height: 22)
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .strokeBorder(isChecked ? Theme.Colors.accent : Theme.Colors.border, lineWidth: 1.5)
                )

            if isChecked {
                Path { path in
                    path.move(to: CGPoint(x: 6, y: 11))
                    path.addLine(to: CGPoint(x: 9.5, y: 14.5))
                    path.addLine(to: CGPoint(x: 16, y: 8))
                }
                .stroke(Theme.Colors.background, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                .frame(width: 22, height: 22)
            }
        }
    }
}

#Preview {
    let tasks = [
        AscendTask(id: UUID(), userId: UUID(), category: "Skincare", title: "Apply SPF 50 moisturizer", completed: true, date: Date()),
        AscendTask(id: UUID(), userId: UUID(), category: "Skincare", title: "Jade roller — 10 min", completed: false, date: Date()),
        AscendTask(id: UUID(), userId: UUID(), category: "Jawline", title: "Gua sha jaw protocol", completed: false, date: Date())
    ]
    TasksCardView(tasks: tasks, onToggle: { _ in })
        .padding()
        .background(Color(hex: "#0a0a0a"))
}
