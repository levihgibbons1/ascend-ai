import SwiftUI

struct ProgressScoreCardView: View {
    let currentScore: Int
    let monthDelta: Int?
    let bestScore: Int
    let bestScoreDate: Date?
    let avgScore: Int
    let scoreSeries: [Int]

    private var deltaText: String {
        guard let d = monthDelta else { return "" }
        return d >= 0 ? "+\(d) this month" : "\(d) this month"
    }

    private var deltaColor: Color {
        guard let d = monthDelta else { return Theme.Colors.textTertiary }
        return d > 0 ? Theme.Colors.success : (d < 0 ? Theme.Colors.error : Theme.Colors.textTertiary)
    }

    private var bestDateLabel: String {
        guard let d = bestScoreDate else { return "" }
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM d"
        return fmt.string(from: d)
    }

    var body: some View {
        HStack(spacing: 10) {
            chartCard
            statColumn
        }
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("30-DAY TREND")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(1.5)
                .padding(.bottom, 5)

            Text("\(currentScore)")
                .font(.system(size: 38, weight: .heavy))
                .foregroundColor(Theme.Colors.accent)
                .kerning(-2)
                .padding(.bottom, 2)

            if let _ = monthDelta {
                Text(deltaText)
                    .font(Theme.Typography.caption())
                    .fontWeight(.semibold)
                    .foregroundColor(deltaColor)
                    .padding(.bottom, 10)
            }

            MiniLineChart(scores: scoreSeries)
                .frame(height: 40)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(
            LinearGradient(
                colors: [Color(hex: "1d1900"), Color(hex: "120f00")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Theme.Colors.accent.opacity(0.16), lineWidth: 1)
        )
    }

    private var statColumn: some View {
        VStack(spacing: 8) {
            StatPillView(label: "BEST", value: "\(bestScore)", sub: bestDateLabel)
            StatPillView(label: "AVG", value: "\(avgScore)", sub: "this month")
        }
        .frame(width: 106)
    }
}

private struct StatPillView: View {
    let label: String
    let value: String
    let sub: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(1.2)
            Text(value)
                .font(.system(size: 22, weight: .heavy))
                .foregroundColor(Theme.Colors.textPrimary)
                .kerning(-1)
                .lineLimit(1)
            Text(sub)
                .font(.system(size: 9))
                .foregroundColor(Theme.Colors.textTertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}

private struct MiniLineChart: View {
    let scores: [Int]

    var body: some View {
        GeometryReader { geo in
            let pts = normalizedPoints(in: geo.size)
            ZStack {
                gradientFill(points: pts, size: geo.size)
                linePath(points: pts)
                    .stroke(Theme.Colors.accent,
                            style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                if let last = pts.last {
                    Circle()
                        .fill(Theme.Colors.accent)
                        .frame(width: 6, height: 6)
                        .position(last)
                }
            }
        }
    }

    private func normalizedPoints(in size: CGSize) -> [CGPoint] {
        guard scores.count >= 2,
              let minV = scores.min().map(Double.init),
              let maxV = scores.max().map(Double.init),
              maxV != minV else {
            return scores.indices.map { i in
                CGPoint(x: CGFloat(i) / CGFloat(max(scores.count - 1, 1)) * size.width, y: size.height / 2)
            }
        }
        return scores.indices.map { i in
            let x = CGFloat(i) / CGFloat(scores.count - 1) * size.width
            let y = size.height - CGFloat((Double(scores[i]) - minV) / (maxV - minV)) * size.height
            return CGPoint(x: x, y: y)
        }
    }

    private func linePath(points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        points.dropFirst().forEach { path.addLine(to: $0) }
        return path
    }

    private func gradientFill(points: [CGPoint], size: CGSize) -> some View {
        var path = Path()
        guard let first = points.first, let last = points.last else { return AnyView(EmptyView()) }
        path.move(to: first)
        points.dropFirst().forEach { path.addLine(to: $0) }
        path.addLine(to: CGPoint(x: last.x, y: size.height))
        path.addLine(to: CGPoint(x: first.x, y: size.height))
        path.closeSubpath()
        return AnyView(path.fill(LinearGradient(
            colors: [Theme.Colors.accent.opacity(0.25), Theme.Colors.accent.opacity(0)],
            startPoint: .top, endPoint: .bottom
        )))
    }
}

#Preview {
    ProgressScoreCardView(
        currentScore: 74, monthDelta: 3,
        bestScore: 76, bestScoreDate: Date(),
        avgScore: 72, scoreSeries: [68,70,71,72,73,74]
    )
    .padding()
    .background(Theme.Colors.background)
}
