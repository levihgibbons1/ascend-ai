import SwiftUI

struct NotificationPermissionView: View {
    let onNext: () -> Void

    @State private var appeared = false
    @State private var isRequesting = false

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            AnimatedGoldSpheres()

            VStack(spacing: 0) {
                Spacer()

                ZStack {
                    Ellipse()
                        .fill(Theme.Colors.accent.opacity(0.18))
                        .frame(width: 90, height: 90)
                        .blur(radius: 24)
                    Image(systemName: "bell.badge.fill")
                        .font(.system(size: 44, weight: .semibold))
                        .foregroundColor(Theme.Colors.accent)
                }
                .padding(.bottom, 28)

                Text("Never miss a day.")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(Theme.Colors.textPrimary)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 12)

                Text("Get reminders to complete your routine and alerts when your re-analysis is ready.")
                    .font(Theme.Typography.bodyMedium())
                    .foregroundColor(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                Spacer()

                VStack(spacing: 12) {
                    Button {
                        guard !isRequesting else { return }
                        isRequesting = true
                        Task {
                            let granted = await NotificationService.shared.requestPermission()
                            if granted {
                                NotificationService.shared.scheduleDailyReminder()
                                NotificationService.shared.scheduleEveningNudge()
                            }
                            onNext()
                        }
                    } label: {
                        Group {
                            if isRequesting {
                                ProgressView()
                                    .tint(Theme.Colors.background)
                            } else {
                                Text("Enable Notifications")
                                    .font(Theme.Typography.headingMedium())
                                    .foregroundColor(Theme.Colors.background)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Theme.Colors.accent)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.button))
                    }

                    Button(action: onNext) {
                        Text("Maybe Later")
                            .font(Theme.Typography.bodyMedium())
                            .foregroundColor(Theme.Colors.textTertiary)
                            .padding(.vertical, 8)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 48)
            }
            .opacity(appeared ? 1 : 0)
            .onAppear {
                withAnimation(.easeIn(duration: 0.4)) { appeared = true }
            }
        }
    }
}

#Preview {
    NotificationPermissionView(onNext: {})
}
