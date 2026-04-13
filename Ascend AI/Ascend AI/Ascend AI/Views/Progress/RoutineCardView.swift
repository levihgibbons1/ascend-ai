import SwiftUI

struct RoutineCardView: View {
    let tasks: [AscendTask]
    let completedCount: Int
    let selectedSlot: ProgressViewModel.RoutineSlot
    let onSlotChange: (ProgressViewModel.RoutineSlot) -> Void

    @State private var tippedTask: AscendTask? = nil

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(tasks.enumerated()), id: \.element.id) { index, task in
                ProgressTaskRowView(task: task, onInfoTap: { tippedTask = task })
                if index < tasks.count - 1 {
                    Rectangle()
                        .fill(Theme.Colors.divider)
                        .frame(height: 0.5)
                        .padding(.horizontal, 16)
                }
            }

            if tasks.isEmpty {
                VStack(spacing: 6) {
                    Text("No \(selectedSlot == .morning ? "morning" : "night") tasks yet.")
                        .font(Theme.Typography.bodySmall())
                        .fontWeight(.medium)
                        .foregroundColor(Theme.Colors.textSecondary)
                    Text("Complete a face scan to generate your routine.")
                        .font(Theme.Typography.caption())
                        .foregroundColor(Theme.Colors.textTertiary)
                        .multilineTextAlignment(.center)
                }
                .padding(20)
            }

            progressFooter
        }
        .background(Theme.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
        .sheet(item: $tippedTask) { task in
            TaskTipSheet(task: task)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }

    private var progressFooter: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color(hex: "2a2200"))
                        .frame(height: 3)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(LinearGradient(
                            colors: [Color(hex: "8a6010"), Theme.Colors.accent],
                            startPoint: .leading, endPoint: .trailing
                        ))
                        .frame(
                            width: tasks.isEmpty ? 0 : geo.size.width * CGFloat(completedCount) / CGFloat(tasks.count),
                            height: 3
                        )
                }
            }
            .frame(height: 3)

            Text("\(completedCount) of \(tasks.count) tasks complete today")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 14)
    }
}

struct RoutineSlotPicker: View {
    let selectedSlot: ProgressViewModel.RoutineSlot
    let onChange: (ProgressViewModel.RoutineSlot) -> Void

    var body: some View {
        HStack(spacing: 2) {
            ForEach([ProgressViewModel.RoutineSlot.morning, .night], id: \.self) { slot in
                Button(action: { onChange(slot) }) {
                    HStack(spacing: 5) {
                        Image(systemName: slot == .morning ? "sunrise" : "moon")
                            .font(.system(size: 11, weight: .semibold))
                        Text(slot == .morning ? "Morning" : "Night")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .foregroundColor(selectedSlot == slot ? Theme.Colors.accent : Theme.Colors.textTertiary)
                    .background(selectedSlot == slot ? Color(hex: "2a2200") : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
        }
        .padding(2)
        .background(Color(hex: "161616"))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(Color.white.opacity(0.07), lineWidth: 1)
        )
    }
}

#Preview {
    let tasks = [
        AscendTask(id: UUID(), userId: UUID(), category: "Skincare", title: "Apply SPF 50 moisturizer", completed: true, date: Date(), slot: "morning"),
        AscendTask(id: UUID(), userId: UUID(), category: "Skincare", title: "Jade roller — 10 min", completed: true, date: Date(), slot: "morning"),
        AscendTask(id: UUID(), userId: UUID(), category: "Jawline", title: "Gua sha jaw protocol", completed: false, date: Date(), slot: "morning"),
    ]
    RoutineCardView(tasks: tasks, completedCount: 2, selectedSlot: .morning, onSlotChange: { _ in })
        .padding()
        .background(Theme.Colors.background)
}
