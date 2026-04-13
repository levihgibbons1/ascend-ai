import SwiftUI

struct WeeklyStripView: View {
    let weekDays: [ProgressViewModel.WeekDay]
    let weekOffset: Int
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onDayTap: (Date) -> Void

    private var weekLabel: String {
        guard let first = weekDays.first, let last = weekDays.last else { return "" }
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM d"
        return "\(fmt.string(from: first.date)) – \(fmt.string(from: last.date))"
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text(weekLabel)
                    .font(Theme.Typography.label())
                    .fontWeight(.semibold)
                    .foregroundColor(Theme.Colors.textSecondary)
                Spacer()
                HStack(spacing: 20) {
                    Button(action: onPrevious) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(Theme.Colors.textTertiary)
                    }
                    Button(action: onNext) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(weekOffset == 0 ? Theme.Colors.textTertiary.opacity(0.3) : Theme.Colors.accent)
                    }
                    .disabled(weekOffset == 0)
                }
            }

            HStack(spacing: 6) {
                ForEach(weekDays) { day in
                    DayCellView(day: day)
                        .onTapGesture { onDayTap(day.date) }
                }
            }
        }
        .padding(16)
        .background(Theme.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}

private struct DayCellView: View {
    let day: ProgressViewModel.WeekDay

    var circleBackground: Color {
        switch day.state {
        case .full:    return Theme.Colors.accent
        case .partial: return Theme.Colors.accent.opacity(0.3)
        case .empty:   return Color(hex: "1d1900")
        case .today:   return Color(hex: "2a2200")
        }
    }

    var circleBorder: Color {
        day.state == .today ? Theme.Colors.accent : .clear
    }

    var labelColor: Color {
        switch day.state {
        case .full, .today: return Theme.Colors.accent
        default:            return Theme.Colors.textTertiary
        }
    }

    var body: some View {
        VStack(spacing: 5) {
            Text(day.initial)
                .font(Theme.Typography.caption())
                .fontWeight(.semibold)
                .foregroundColor(labelColor)

            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(circleBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(circleBorder, lineWidth: 1.5)
                    )
                    .aspectRatio(1, contentMode: .fit)

                if day.state == .full {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(Theme.Colors.background)
                } else if day.state == .partial {
                    Text("\(day.completedCount)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Theme.Colors.accent)
                } else if day.state == .today {
                    Circle()
                        .fill(Theme.Colors.accent)
                        .frame(width: 5, height: 5)
                }
            }

            Text(day.state == .today ? "Today" : "\(day.completedCount)/\(day.totalCount)")
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(labelColor)
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    let days = (0..<7).map { i in
        ProgressViewModel.WeekDay(
            id: i,
            date: Calendar.current.date(byAdding: .day, value: i - 6, to: Date())!,
            initial: ["M","T","W","T","F","S","S"][i],
            state: [.full, .partial, .full, .empty, .full, .full, .today][i],
            completedCount: [3, 2, 3, 0, 3, 3, 0][i],
            totalCount: 3
        )
    }
    WeeklyStripView(weekDays: days, weekOffset: 0, onPrevious: {}, onNext: {}, onDayTap: { _ in })
        .padding()
        .background(Theme.Colors.background)
}
