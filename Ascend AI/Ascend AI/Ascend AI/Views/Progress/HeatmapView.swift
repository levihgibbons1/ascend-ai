import SwiftUI

struct HeatmapView: View {
    let days: [ProgressViewModel.HeatmapDay]

    private static let cellSize: CGFloat = 10
    private static let cellSpacing: CGFloat = 3

    private var placeholderWeeks: [[ProgressViewModel.HeatmapDay]] {
        (0..<26).map { w in
            (0..<7).map { d in
                ProgressViewModel.HeatmapDay(id: "\(w)-\(d)", date: Date.distantPast, level: 0)
            }
        }
    }

    private var weeks: [[ProgressViewModel.HeatmapDay]] {
        guard !days.isEmpty else { return placeholderWeeks }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let firstWeekday = (calendar.component(.weekday, from: days[0].date) + 5) % 7
        var result: [[ProgressViewModel.HeatmapDay]] = []
        var week: [ProgressViewModel.HeatmapDay] = []
        for _ in 0..<firstWeekday {
            week.append(ProgressViewModel.HeatmapDay(id: UUID().uuidString, date: Date.distantPast, level: -1))
        }
        for day in days {
            week.append(day)
            if week.count == 7 {
                result.append(week)
                week = []
            }
        }
        if !week.isEmpty {
            while week.count < 7 {
                week.append(ProgressViewModel.HeatmapDay(id: UUID().uuidString, date: Date.distantPast, level: -1))
            }
            result.append(week)
        }
        return result
    }

    private var monthLabels: [(String, Int)] {
        guard !days.isEmpty, !weeks.isEmpty else { return [] }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        var result: [(String, Int)] = []
        var lastMonth = -1
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM"
        for (index, week) in weeks.enumerated() {
            let firstReal = week.first(where: { $0.level >= 0 })
            guard let day = firstReal else { continue }
            let month = calendar.component(.month, from: day.date)
            if month != lastMonth {
                result.append((fmt.string(from: day.date), index))
                lastMonth = month
            }
        }
        return result
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("ALL TIME · TASK COMPLETION")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(1.2)
                .padding(.bottom, 12)

            ScrollView(.horizontal, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 4) {
                    monthLabelRow

                    HStack(alignment: .top, spacing: 0) {
                        VStack(alignment: .trailing, spacing: Self.cellSpacing) {
                            ForEach(["M", "", "W", "", "F", "", "S"], id: \.self) { label in
                                Text(label)
                                    .font(.system(size: 7))
                                    .foregroundColor(Theme.Colors.textTertiary.opacity(0.5))
                                    .frame(width: 10, height: Self.cellSize)
                            }
                        }
                        .padding(.trailing, 4)

                        HStack(alignment: .top, spacing: Self.cellSpacing) {
                            ForEach(Array(weeks.enumerated()), id: \.offset) { _, week in
                                VStack(spacing: Self.cellSpacing) {
                                    ForEach(week) { day in
                                        RoundedRectangle(cornerRadius: 2)
                                            .fill(cellColor(level: day.level))
                                            .frame(width: Self.cellSize, height: Self.cellSize)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.bottom, 4)
            }

            HStack(spacing: 4) {
                Spacer()
                Text("Less")
                    .font(.system(size: 9))
                    .foregroundColor(Theme.Colors.textTertiary.opacity(0.5))
                ForEach([0, 1, 2, 3], id: \.self) { level in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(cellColor(level: level))
                        .frame(width: 8, height: 8)
                }
                Text("More")
                    .font(.system(size: 9))
                    .foregroundColor(Theme.Colors.textTertiary.opacity(0.5))
            }
            .padding(.top, 10)
        }
        .padding(16)
        .background(Theme.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private var monthLabelRow: some View {
        ZStack(alignment: .topLeading) {
            HStack(spacing: Self.cellSpacing) {
                ForEach(Array(weeks.enumerated()), id: \.offset) { _, _ in
                    Color.clear.frame(width: Self.cellSize)
                }
            }
            .padding(.leading, 14 + 4)

            HStack(spacing: 0) {
                Color.clear.frame(width: 14 + 4)
                ForEach(monthLabels, id: \.1) { label, colIndex in
                    let offset = CGFloat(colIndex) * (Self.cellSize + Self.cellSpacing)
                    Text(label)
                        .font(.system(size: 8))
                        .foregroundColor(Theme.Colors.textTertiary.opacity(0.5))
                        .offset(x: offset)
                        .frame(width: 0, alignment: .leading)
                }
            }
        }
        .frame(height: 12)
    }

    private func cellColor(level: Int) -> Color {
        switch level {
        case -1: return .clear
        case 0:  return Color(hex: "1e1e1e")
        case 1:  return Theme.Colors.accent.opacity(0.22)
        case 2:  return Theme.Colors.accent.opacity(0.5)
        case 3:  return Theme.Colors.accent
        default: return .clear
        }
    }
}

#Preview {
    let calendar = Calendar.current
    let today = Date()
    let days: [ProgressViewModel.HeatmapDay] = (0..<90).reversed().map { offset in
        let date = calendar.date(byAdding: .day, value: -offset, to: today)!
        let fmt = ISO8601DateFormatter()
        fmt.formatOptions = [.withFullDate]
        return ProgressViewModel.HeatmapDay(id: fmt.string(from: date), date: date, level: Int.random(in: 0...3))
    }
    HeatmapView(days: days)
        .padding()
        .background(Theme.Colors.background)
}
