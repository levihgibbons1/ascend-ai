import SwiftUI

struct HorizontalBarRow: View {
    let label: String
    let percent: Double
    let isHighlighted: Bool

    var body: some View {
        HStack(spacing: 12) {
            Text(label)
                .font(.system(size: 14))
                .foregroundColor(Theme.Colors.textPrimary)
                .frame(width: 110, alignment: .leading)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Theme.Colors.border)
                        .frame(height: 8)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(isHighlighted ? Theme.Colors.accent : Color.white.opacity(0.5))
                        .frame(width: geo.size.width * CGFloat(percent / 100), height: 8)
                }
            }
            .frame(height: 8)

            Text(percentString)
                .font(.system(size: 14, weight: isHighlighted ? .bold : .regular))
                .foregroundColor(isHighlighted ? Theme.Colors.accent : Theme.Colors.textPrimary)
                .frame(width: 44, alignment: .trailing)
        }
    }

    private var percentString: String {
        if percent == Double(Int(percent)) {
            return String(format: "%.0f%%", percent)
        } else {
            return String(format: "%.1f%%", percent)
        }
    }
}
