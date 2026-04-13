import SwiftUI

private struct BarEntry: Identifiable {
    let id = UUID()
    let x: String
    let val: Int
    let isHighlighted: Bool
}

struct PainAttractionInequalityView: View {
    let onNext: () -> Void
    let onBack: () -> Void

    private let bars: [BarEntry] = [
        BarEntry(x: "10%",  val: 2,  isHighlighted: false),
        BarEntry(x: "20%",  val: 3,  isHighlighted: false),
        BarEntry(x: "30%",  val: 4,  isHighlighted: false),
        BarEntry(x: "40%",  val: 5,  isHighlighted: false),
        BarEntry(x: "50%",  val: 6,  isHighlighted: false),
        BarEntry(x: "60%",  val: 8,  isHighlighted: false),
        BarEntry(x: "70%",  val: 12, isHighlighted: false),
        BarEntry(x: "80%",  val: 18, isHighlighted: false),
        BarEntry(x: "90%",  val: 28, isHighlighted: false),
        BarEntry(x: "100%", val: 58, isHighlighted: true)
    ]

    private let maxVal: CGFloat = 58
    private let chartHeight: CGFloat = 160

    @State private var appeared = false

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            AnimatedGoldSpheres()

            VStack(alignment: .leading, spacing: 0) {
                Button(action: onBack) {
                    Text("←")
                        .font(.system(size: 20))
                        .foregroundColor(Theme.Colors.textPrimary)
                }
                .padding(.bottom, 20)

                Text("% OF TOTAL MATCHES & ATTENTION")
                    .font(.system(size: 11, weight: .medium))
                    .tracking(1.5)
                    .foregroundColor(Theme.Colors.textTertiary)
                    .padding(.bottom, 12)

                // Annotation above chart, left-aligned
                Text("Top 10% get 58% of all attention")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Theme.Colors.accent)
                    .padding(.bottom, 8)

                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(Array(bars.enumerated()), id: \.offset) { index, bar in
                        let barH: CGFloat = max(8, CGFloat(bar.val) / maxVal * chartHeight)
                        Rectangle()
                            .fill(bar.isHighlighted ? Theme.Colors.accent : Color.white.opacity(0.4))
                            .frame(height: appeared ? barH : 2)
                            .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
                            .frame(maxWidth: .infinity)
                            .animation(.easeOut(duration: 0.5).delay(Double(index) * 0.06), value: appeared)
                    }
                }
                .frame(height: chartHeight, alignment: .bottom)

                HStack(spacing: 6) {
                    ForEach(bars) { bar in
                        Text(bar.x)
                            .font(.system(size: 9))
                            .foregroundColor(Theme.Colors.textTertiary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.top, 8)

                Spacer()

                Text("The Attraction Inequality")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(Theme.Colors.textPrimary)
                    .padding(.bottom, 12)

                Text("The top 10% of men receive 58% of all attention. Ascend AI is built to get you into that 10%.")
                    .font(.system(size: 15))
                    .foregroundColor(Theme.Colors.textSecondary)
                    .lineSpacing(4)
                    .padding(.bottom, 20)

                OnboardingPrimaryButton("Next", action: onNext)
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 40)
        }
        .onAppear {
            withAnimation {
                appeared = true
            }
        }
    }
}
