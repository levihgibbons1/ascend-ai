import SwiftUI
import RevenueCat

struct PaywallView: View {
    let onComplete: () -> Void

    @Environment(PurchaseService.self) private var purchaseService
    @Environment(\.openURL) private var openURL

    private let privacyURL = URL(string: "https://ascendyourself.com/privacy")!
    private let termsURL = URL(string: "https://ascendyourself.com/terms")!

    @State private var selectedPlan: PaywallPlan = .yearly
    @State private var offering: Offering? = nil
    @State private var isPurchasing = false
    @State private var errorMessage: String? = nil
    @State private var crownAppeared = false
    @State private var borderPulse = false

    enum PaywallPlan { case monthly, yearly }

    private struct TimelineItem {
        let icon: String
        let label: String
        let desc: String
    }

    private let timelineItems = [
        TimelineItem(icon: "lock.open.fill",  label: "Today",  desc: "Unlock your AI analysis & personalized routine"),
        TimelineItem(icon: "flame.fill",       label: "Day 5",  desc: "Users report visible progress in skin & grooming"),
        TimelineItem(icon: "crown.fill",       label: "Day 10", desc: "Start looking and feeling like a different person"),
    ]

    private let col1 = ["AI Facial Analysis & Score", "Weekly Progress Tracking", "Streak & Habit System"]
    private let col2 = ["Personalized Daily Routine", "Skin, Hair, Jaw & Style Plans"]

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            AnimatedGoldSpheres()

            VStack(alignment: .center, spacing: 0) {
                // Crown + title
                VStack(spacing: 8) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundColor(Theme.Colors.accent)
                        .offset(y: crownAppeared ? 0 : -20)
                        .opacity(crownAppeared ? 1 : 0)
                        .animation(.spring(response: 0.5, dampingFraction: 0.7).delay(0.2), value: crownAppeared)

                    Text("Ascend Elite")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundColor(Theme.Colors.textPrimary)
                        .tracking(-0.5)

                    Text("Everything you need to become top-tier attractive.")
                        .font(.system(size: 14))
                        .foregroundColor(Theme.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.bottom, 22)

                // Social proof pills
                HStack(spacing: 10) {
                    socialPill(icon: "person.2.fill", topText: "50,000+ Men", bottomText: "Ascending Daily")
                    socialPill(icon: "star.fill", topText: "4.8 Stars", bottomText: "App Store")
                }
                .padding(.bottom, 22)

                // Timeline card
                VStack(spacing: 0) {
                    ForEach(Array(timelineItems.enumerated()), id: \.offset) { index, item in
                        HStack(alignment: .top, spacing: 16) {
                            VStack(spacing: 0) {
                                Image(systemName: item.icon)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(Theme.Colors.accent)
                                    .frame(width: 20, height: 20)
                                if index < timelineItems.count - 1 {
                                    Rectangle()
                                        .fill(Theme.Colors.border)
                                        .frame(width: 1)
                                        .frame(minHeight: 24)
                                        .padding(.vertical, 5)
                                }
                            }
                            .frame(width: 20)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.label)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(Theme.Colors.accent)
                                Text(item.desc)
                                    .font(.system(size: 12))
                                    .foregroundColor(Theme.Colors.textSecondary)
                            }
                            .padding(.bottom, index < timelineItems.count - 1 ? 16 : 0)

                            Spacer()
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 18)
                .background(Theme.Colors.surface)
                .cornerRadius(16)
                .padding(.bottom, 20)

                // Feature checklist — 2 columns
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(col1, id: \.self) { feature in
                            featureRow(feature)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(col2, id: \.self) { feature in
                            featureRow(feature)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.bottom, 20)

                // Plan toggle
                HStack(spacing: 0) {
                    toggleButton(label: "Monthly", plan: .monthly)
                    toggleButton(label: "Yearly", plan: .yearly)
                }
                .padding(3)
                .background(Theme.Colors.surfaceElevated)
                .clipShape(Capsule())
                .padding(.bottom, 14)

                // Pricing card
                ZStack(alignment: .topTrailing) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 2) {
                            if selectedPlan == .yearly {
                                HStack(alignment: .lastTextBaseline, spacing: 2) {
                                    Text("$49.99")
                                        .font(.system(size: 30, weight: .heavy))
                                        .foregroundColor(Theme.Colors.textPrimary)
                                        .tracking(-0.5)
                                    Text("/yr")
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundColor(Theme.Colors.textSecondary)
                                }
                                Text("Just $4.17/mo \u{00B7} Save 58%")
                                    .font(.system(size: 13))
                                    .foregroundColor(Theme.Colors.accent)
                            } else {
                                HStack(alignment: .lastTextBaseline, spacing: 2) {
                                    Text("$9.99")
                                        .font(.system(size: 30, weight: .heavy))
                                        .foregroundColor(Theme.Colors.textPrimary)
                                        .tracking(-0.5)
                                    Text("/mo")
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundColor(Theme.Colors.textSecondary)
                                }
                                Text("Billed monthly")
                                    .font(.system(size: 13))
                                    .foregroundColor(Theme.Colors.textSecondary)
                            }
                        }

                        Spacer()

                        if selectedPlan == .yearly {
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("billed as")
                                    .font(.system(size: 12))
                                    .foregroundColor(Theme.Colors.textTertiary)
                                Text("one payment")
                                    .font(.system(size: 12))
                                    .foregroundColor(Theme.Colors.textTertiary)
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 16)
                    .background(Theme.Colors.surface)
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Theme.Colors.accent.opacity(borderPulse ? 0.55 : 1.0), lineWidth: 1.5)
                    )

                    if selectedPlan == .yearly {
                        Text("MOST POPULAR")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1)
                            .foregroundColor(.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 2)
                            .background(Theme.Colors.accent)
                            .clipShape(Capsule())
                            .offset(x: -16, y: -11)
                    }
                }
                .padding(.bottom, 20)

                // Error
                if let error = errorMessage {
                    Text(error)
                        .font(.system(size: 13))
                        .foregroundColor(Theme.Colors.error)
                        .multilineTextAlignment(.center)
                        .padding(.bottom, 10)
                }

                // CTA button
                OnboardingPrimaryButton("Start Free Trial \u{2192}", isLoading: isPurchasing) {
                    Task { await handlePurchase() }
                }
                .overlay(ShimmerOverlay().cornerRadius(Theme.Radius.button))
                .padding(.bottom, 14)

                #if DEBUG
                Button("Skip Paywall (Debug)") { onComplete() }
                    .font(.system(size: 12))
                    .foregroundColor(Theme.Colors.textTertiary)
                    .padding(.bottom, 8)
                #endif

                // Legal
                VStack(spacing: 5) {
                    Text("3 days free, then \(selectedPlan == .yearly ? "$49.99/yr" : "$9.99/mo"). Cancel anytime.")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.Colors.textTertiary)
                        .multilineTextAlignment(.center)

                    HStack(spacing: 0) {
                        Button("Restore Purchases") { Task { await handleRestore() } }
                        Text(" \u{00B7} ")
                        Button("Privacy Policy") { openURL(privacyURL) }
                        Text(" \u{00B7} ")
                        Button("Terms") { openURL(termsURL) }
                    }
                    .font(.system(size: 11))
                    .foregroundColor(Theme.Colors.textTertiary)
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 52)
            .padding(.bottom, 24)
        }
        .task {
            offering = try? await purchaseService.currentOffering()
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7).delay(0.1)) {
                crownAppeared = true
            }
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                borderPulse = true
            }
        }
    }

    @ViewBuilder
    private func socialPill(icon: String, topText: String, bottomText: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Theme.Colors.accent)
            VStack(alignment: .leading, spacing: 1) {
                Text(topText)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Theme.Colors.textPrimary)
                Text(bottomText)
                    .font(.system(size: 11))
                    .foregroundColor(Theme.Colors.textSecondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.Colors.surface)
        .clipShape(Capsule())
        .overlay(Capsule().stroke(Theme.Colors.accent, lineWidth: 1))
    }

    @ViewBuilder
    private func featureRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "checkmark")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(Theme.Colors.accent)
                .padding(.top, 1)
            Text(text)
                .font(.system(size: 12))
                .foregroundColor(Theme.Colors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private func toggleButton(label: String, plan: PaywallPlan) -> some View {
        let selected = selectedPlan == plan
        Button { selectedPlan = plan } label: {
            Text(label)
                .font(.system(size: 14, weight: selected ? .bold : .medium))
                .foregroundColor(selected ? .black : Theme.Colors.textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(selected ? Theme.Colors.accent : Color.clear)
                .clipShape(Capsule())
        }
    }

    private func handlePurchase() async {
        isPurchasing = true
        errorMessage = nil

        guard let offering else {
            isPurchasing = false
            onComplete()
            return
        }

        let targetID = selectedPlan == .yearly ? "ascend_yearly" : "ascend_monthly"
        let package = offering.availablePackages.first {
            $0.storeProduct.productIdentifier == targetID
        } ?? offering.availablePackages.first

        guard let package else {
            isPurchasing = false
            onComplete()
            return
        }

        do {
            let purchased = try await purchaseService.purchase(package)
            isPurchasing = false
            if purchased { onComplete() }
        } catch {
            isPurchasing = false
            errorMessage = error.localizedDescription
        }
    }

    private func handleRestore() async {
        isPurchasing = true
        errorMessage = nil
        do {
            try await purchaseService.restorePurchases()
            isPurchasing = false
            if purchaseService.isPro { onComplete() }
        } catch {
            isPurchasing = false
            errorMessage = error.localizedDescription
        }
    }
}
