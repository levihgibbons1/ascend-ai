import SwiftUI

private struct Segment {
    let name: String
    let pct: Double
    let gold: Bool
}

private struct SegmentedBarRow: View {
    let rowLabel: String
    let segments: [Segment]
    var progress: CGFloat = 1.0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(rowLabel.uppercased())
                .font(.system(size: 11, weight: .medium))
                .tracking(1.5)
                .foregroundColor(Theme.Colors.textTertiary)

            GeometryReader { geo in
                HStack(spacing: 3) {
                    ForEach(segments, id: \.name) { seg in
                        ZStack {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(seg.gold ? Theme.Colors.accent : Color.white.opacity(0.15))
                            VStack(spacing: 2) {
                                Text("\(Int(seg.pct))%")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(seg.gold ? .black : Theme.Colors.textPrimary)
                                Text(seg.name)
                                    .font(.system(size: 9))
                                    .foregroundColor(seg.gold ? .black.opacity(0.7) : Theme.Colors.textSecondary)
                                    .minimumScaleFactor(0.6)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 4)
                        }
                        .frame(width: max(10, geo.size.width * seg.pct / 100 - 2))
                    }
                }
                .mask(
                    Rectangle()
                        .frame(width: geo.size.width * progress)
                        .frame(maxWidth: .infinity, alignment: .leading)
                )
            }
            .frame(height: 52)
        }
    }
}

struct PainLooksGapView: View {
    let onNext: () -> Void
    let onBack: () -> Void

    @State private var barProgress: CGFloat = 0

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
                .padding(.bottom, 24)

                Text("THE LOOKS GAP")
                    .font(.system(size: 12, weight: .medium))
                    .tracking(2)
                    .foregroundColor(Theme.Colors.textTertiary)
                    .padding(.bottom, 12)

                Text("What actually attracts women")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(Theme.Colors.textPrimary)
                    .padding(.bottom, 8)

                Text("Women prioritize looks far more than men admit. The data doesn't lie.")
                    .font(.system(size: 15))
                    .foregroundColor(Theme.Colors.textSecondary)
                    .lineSpacing(4)
                    .padding(.bottom, 32)

                SegmentedBarRow(
                    rowLabel: "Men",
                    segments: [
                        Segment(name: "Personality", pct: 40, gold: false),
                        Segment(name: "Looks", pct: 35, gold: true),
                        Segment(name: "Humor", pct: 25, gold: false)
                    ],
                    progress: barProgress
                )
                .padding(.bottom, 20)

                SegmentedBarRow(
                    rowLabel: "Women",
                    segments: [
                        Segment(name: "Looks", pct: 55, gold: true),
                        Segment(name: "Status", pct: 25, gold: false),
                        Segment(name: "Personality", pct: 20, gold: false)
                    ],
                    progress: barProgress
                )
                .padding(.bottom, 12)

                Text("Source: Journal of Personality and Social Psychology")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.Colors.textTertiary)

                Spacer()

                Text("The Looks Gap")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(Theme.Colors.textPrimary)
                    .padding(.bottom, 12)

                Text("Attractiveness is the single highest-leverage thing you can improve. Everything else follows from it.")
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
            withAnimation(.easeOut(duration: 0.9).delay(0.2)) {
                barProgress = 1.0
            }
        }
    }
}
