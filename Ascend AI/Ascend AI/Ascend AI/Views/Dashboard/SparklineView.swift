import SwiftUI

struct SparklineView: View {
    let scores: [Int]

    private var trendLabel: String {
        guard scores.count >= 2 else { return "" }
        let delta = scores[0] - scores[scores.count - 1]
        if delta > 0 { return "Trending up" }
        if delta < 0 { return "Trending down" }
        return "Holding steady"
    }

    private var trendColor: Color {
        guard scores.count >= 2 else { return Theme.Colors.textTertiary }
        let delta = scores[0] - scores[scores.count - 1]
        if delta > 0 { return Theme.Colors.success }
        if delta < 0 { return Theme.Colors.error }
        return Theme.Colors.textTertiary
    }

    var body: some View {
        Group {
            if scores.count >= 2 {
                VStack(alignment: .leading, spacing: 8) {
                    Text("30-DAY TREND")
                        .font(Theme.Typography.caption())
                        .foregroundColor(Theme.Colors.textTertiary)
                        .kerning(1.5)
                    chartArea
                        .frame(height: 38)
                    Text(trendLabel)
                        .font(Theme.Typography.caption())
                        .fontWeight(.semibold)
                        .foregroundColor(trendColor)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else {
                VStack(spacing: 0) {
                    Text("30-DAY TREND")
                        .font(Theme.Typography.caption())
                        .foregroundColor(Theme.Colors.textTertiary)
                        .kerning(1.5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Spacer()
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.system(size: 22, weight: .light))
                        .foregroundColor(Theme.Colors.accent.opacity(0.55))
                    Spacer().frame(height: 8)
                    Text("Your journey starts here")
                        .font(Theme.Typography.caption())
                        .fontWeight(.semibold)
                        .foregroundColor(Theme.Colors.textSecondary)
                    Spacer().frame(height: 3)
                    Text("Scan to begin tracking")
                        .font(Theme.Typography.caption())
                        .foregroundColor(Theme.Colors.textTertiary)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(14)
        .background(Theme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var chartArea: some View {
        GeometryReader { geo in
            let points = normalizedPoints(in: geo.size)
            ZStack {
                gradientFill(points: points, size: geo.size)
                linePath(points: points)
                    .stroke(
                        Theme.Colors.accent,
                        style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)
                    )
                if let last = points.last {
                    Circle()
                        .fill(Theme.Colors.accent)
                        .frame(width: 6, height: 6)
                        .position(last)
                }
            }
        }
    }

    private func normalizedPoints(in size: CGSize) -> [CGPoint] {
        let reversed = scores.reversed().map { Double($0) }
        guard let minVal = reversed.min(), let maxVal = reversed.max(), maxVal != minVal else {
            return reversed.enumerated().map { i, _ in
                CGPoint(x: CGFloat(i) / CGFloat(reversed.count - 1) * size.width,
                        y: size.height / 2)
            }
        }
        return reversed.enumerated().map { i, score in
            let x = CGFloat(i) / CGFloat(reversed.count - 1) * size.width
            let y = size.height - CGFloat((score - minVal) / (maxVal - minVal)) * size.height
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
        let path = fillPath(points: points, size: size)
        return path
            .fill(
                LinearGradient(
                    colors: [Theme.Colors.accent.opacity(0.25), Theme.Colors.accent.opacity(0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
    }

    private func fillPath(points: [CGPoint], size: CGSize) -> Path {
        var path = Path()
        guard let first = points.first, let last = points.last else { return path }
        path.move(to: first)
        points.dropFirst().forEach { path.addLine(to: $0) }
        path.addLine(to: CGPoint(x: last.x, y: size.height))
        path.addLine(to: CGPoint(x: first.x, y: size.height))
        path.closeSubpath()
        return path
    }
}

#Preview {
    HStack(spacing: 10) {
        SparklineView(scores: [81, 79, 78, 77, 75, 74, 72, 71, 70, 68])
        SparklineView(scores: [74])
        SparklineView(scores: [])
    }
    .padding()
    .background(Color(hex: "#0a0a0a"))
}
