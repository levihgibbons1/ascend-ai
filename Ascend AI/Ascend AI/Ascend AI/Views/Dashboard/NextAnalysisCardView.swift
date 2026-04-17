import SwiftUI

struct NextAnalysisCardView: View {
    let daysSinceLastAnalysis: Int?
    let onTap: () -> Void

    private var daysRemaining: Int {
        guard let days = daysSinceLastAnalysis else { return 0 }
        return max(0, 7 - days)
    }

    private var isUnlocked: Bool {
        guard let days = daysSinceLastAnalysis else { return false }
        return days >= 7
    }

    private var isFirstScan: Bool { daysSinceLastAnalysis == nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(isFirstScan ? "YOUR BASELINE" : "NEXT ANALYSIS")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.analysisCardLabel)
                .kerning(1.5)
                .padding(.bottom, 4)

            Text(isFirstScan ? "Get your score" : "Rescan face")
                .font(Theme.Typography.bodySmall())
                .fontWeight(.bold)
                .foregroundColor(Theme.Colors.accent)

            Text(isFirstScan ? "See where you stand" : "Track your changes")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.analysisCardSubtitle)
                .padding(.bottom, 10)

            Spacer()

            Text(isFirstScan ? "START" : (isUnlocked ? "READY" : "\(daysRemaining) DAYS"))
                .font(Theme.Typography.caption())
                .fontWeight(.heavy)
                .foregroundColor(.black)
                .kerning(1)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Theme.Colors.accent)
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            LinearGradient(
                colors: [Theme.Colors.analysisCardBackground1, Theme.Colors.analysisCardBackground2],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Theme.Colors.accent.opacity(0.25), lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            guard isUnlocked || isFirstScan else { return }
            onTap()
        }
        .opacity((isUnlocked || isFirstScan) ? 1.0 : 0.85)
    }
}

#Preview {
    HStack(spacing: 10) {
        NextAnalysisCardView(daysSinceLastAnalysis: 2, onTap: {})
        NextAnalysisCardView(daysSinceLastAnalysis: 7, onTap: {})
        NextAnalysisCardView(daysSinceLastAnalysis: nil, onTap: {})
    }
    .frame(height: 130)
    .padding()
    .background(Color(hex: "#0a0a0a"))
}
