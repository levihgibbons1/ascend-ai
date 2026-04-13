import SwiftUI

struct OnboardingQuizOption: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 17, weight: isSelected ? .bold : .semibold))
                .tracking(-0.3)
                .foregroundColor(isSelected ? Theme.Colors.accent : Theme.Colors.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
                .padding(.horizontal, 20)
                .background(isSelected ? Theme.Colors.surfaceElevated : Theme.Colors.surface)
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(
                            isSelected ? Theme.Colors.accent : Theme.Colors.border,
                            lineWidth: isSelected ? 1.5 : 1
                        )
                )
                .shadow(
                    color: isSelected ? Theme.Colors.accent.opacity(0.25) : .clear,
                    radius: 12, x: 0, y: 0
                )
        }
        .scaleEffect(isSelected ? 1.02 : 1.0)
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isSelected)
    }
}
