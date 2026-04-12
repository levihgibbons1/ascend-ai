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

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .bottom, spacing: 16) {
                Text("\(score)")
                    .font(Theme.Typography.displayLarge())
                    .foregroundColor(Theme.Colors.accent)
                    .kerning(-3)

                VStack(alignment: .leading, spacing: 4) {
                    Text("APPEARANCE")
                        .font(Theme.Typography.caption())
                        .foregroundColor(Theme.Colors.textTertiary)
                        .kerning(1.5)
                    if let delta {
                        Text(deltaText)
                            .font(Theme.Typography.bodySmall())
                            .fontWeight(.semibold)
                            .foregroundColor(deltaColor)
                    }
                }
                .padding(.bottom, 8)
            }
            .padding(.bottom, 16)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(hex: "#2a2000"))
                        .frame(height: 3)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "#8a6010"), Theme.Colors.accent],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * CGFloat(score) / 100, height: 3)
                }
            }
            .frame(height: 3)
            .padding(.bottom, 5)

            HStack {
                Text("0")
                Spacer()
                Text("Avg \(avgScore)")
                Spacer()
                Text("100")
            }
            .font(Theme.Typography.caption())
            .foregroundColor(Theme.Colors.textTertiary)
        }
        .padding(22)
        .background(
            LinearGradient(
                colors: [Color(hex: "#1d1900"), Color(hex: "#120f00")],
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
        ScoreCardView(score: 61, delta: nil, avgScore: 61)
    }
    .padding()
    .background(Color(hex: "#0a0a0a"))
}
