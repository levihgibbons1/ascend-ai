import SwiftUI

struct StreakCardView: View {
    let streak: Int
    let dotStates: [DashboardViewModel.DotState]

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text("\(streak)")
                        .font(.system(size: 40, weight: .heavy, design: .default))
                        .foregroundColor(Theme.Colors.textPrimary)
                        .kerning(-2)
                    Text("days")
                        .font(Theme.Typography.bodySmall())
                        .fontWeight(.semibold)
                        .foregroundColor(Theme.Colors.textSecondary)
                }
                Text(streak == 0 ? "START TODAY" : "CONSISTENT")
                    .font(Theme.Typography.caption())
                    .foregroundColor(streak == 0 ? Theme.Colors.accent.opacity(0.7) : Theme.Colors.textTertiary)
                    .kerning(1.2)
            }

            Spacer()

            HStack(spacing: 6) {
                ForEach(dotStates.indices, id: \.self) { index in
                    DotView(state: dotStates[index])
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(Theme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}

private struct DotView: View {
    let state: DashboardViewModel.DotState

    var body: some View {
        Circle()
            .fill(fill)
            .frame(width: 10, height: 10)
            .overlay(
                Circle()
                    .strokeBorder(stroke, lineWidth: 1.5)
            )
            .shadow(color: state == .complete ? Theme.Colors.accent.opacity(0.4) : .clear, radius: 3)
    }

    private var fill: Color {
        switch state {
        case .complete: return Theme.Colors.accent
        case .today:    return Color(hex: "#2a2200")
        case .missed:   return Color(hex: "#222222")
        }
    }

    private var stroke: Color {
        switch state {
        case .complete: return Theme.Colors.accent
        case .today:    return Theme.Colors.accent
        case .missed:   return Color(hex: "#333333")
        }
    }
}

#Preview {
    let states: [DashboardViewModel.DotState] = [.complete, .complete, .complete, .complete, .complete, .complete, .today]
    StreakCardView(streak: 12, dotStates: states)
        .padding()
        .background(Color(hex: "#0a0a0a"))
}
