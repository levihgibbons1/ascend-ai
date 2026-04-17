import SwiftUI

struct ScoreCardView: View {
    let score: Int
    let delta: Int?
    let avgScore: Int

    private var deltaText: String {
        guard let delta else { return "" }
        return delta >= 0 ? "+\(delta) this week" : "\(delta) this week"
    }

    private var deltaColor: Color {
        guard let delta else { return Theme.Colors.textTertiary }
        if delta > 0 { return Theme.Colors.success }
        if delta < 0 { return Theme.Colors.error }
        return Theme.Colors.textTertiary
    }

    private var tierLabel: String {
        if score == 0 { return "Your baseline is set" }
        if score >= 85 { return "Top Tier" }
        if score >= 70 { return "Above Average" }
        if score >= 55 { return "Average" }
        if score >= 40 { return "Below Average" }
        return "Room to Grow"
    }

    private var tierColor: Color {
        if score == 0 { return Theme.Colors.accent.opacity(0.7) }
        if score >= 70 { return Theme.Colors.success }
        if score >= 55 { return Theme.Colors.textSecondary }
        return Theme.Colors.textTertiary
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .bottom, spacing: 14) {
                Text("\(score)")
                    .font(Theme.Typography.displayLarge())
                    .foregroundColor(Theme.Colors.accent)
                    .kerning(-3)

                VStack(alignment: .leading, spacing: 4) {
                    Text("APPEARANCE SCORE")
                        .font(Theme.Typography.caption())
                        .foregroundColor(Theme.Colors.textTertiary)
                        .kerning(1.5)
                    if delta != nil {
                        Text(deltaText)
                            .font(Theme.Typography.bodySmall())
                            .fontWeight(.semibold)
                            .foregroundColor(deltaColor)
                    }
                }
                .padding(.bottom, 8)
            }
            .padding(.bottom, 14)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Theme.Colors.scoreCardTrack)
                        .frame(height: 4)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(
                                colors: [Theme.Colors.scoreCardBarStart, Theme.Colors.accent],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * CGFloat(score) / 100, height: 4)
                    Rectangle()
                        .fill(Color.white.opacity(0.22))
                        .frame(width: 1.5, height: 10)
                        .offset(x: geo.size.width * CGFloat(avgScore) / 100 - 0.75)
                }
            }
            .frame(height: 10)
            .padding(.bottom, 10)

            HStack {
                Text(tierLabel)
                    .font(Theme.Typography.caption())
                    .fontWeight(.semibold)
                    .foregroundColor(tierColor)
                Spacer()
                Text("avg · \(avgScore)")
                    .font(Theme.Typography.caption())
                    .foregroundColor(Theme.Colors.textTertiary)
            }
        }
        .padding(22)
        .background(
            LinearGradient(
                colors: [Theme.Colors.scoreCardBackground1, Theme.Colors.scoreCardBackground2],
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
}

#Preview {
    VStack(spacing: 16) {
        ScoreCardView(score: 74, delta: 3, avgScore: 61)
        ScoreCardView(score: 58, delta: -2, avgScore: 61)
        ScoreCardView(score: 0, delta: nil, avgScore: 61)
    }
    .padding()
    .background(Color(hex: "#0a0a0a"))
}
