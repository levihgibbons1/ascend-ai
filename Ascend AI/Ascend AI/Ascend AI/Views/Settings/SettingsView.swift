import SwiftUI
import StoreKit

struct SettingsView: View {
    @Environment(SettingsViewModel.self) private var viewModel
    @Environment(\.openURL) private var openURL
    @AppStorage("hapticFeedbackEnabled") private var hapticFeedbackEnabled: Bool = true

    private let privacyURL = URL(string: "https://ascendyourself.com/privacy")!
    private let tosURL = URL(string: "https://ascendyourself.com/terms")!
    private let faqURL = URL(string: "https://ascendyourself.com/faq")!
    private let feedbackEmail = "support@ascendyourself.com"

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.timeStyle = .short
        f.dateStyle = .none
        return f
    }()

    var body: some View {
        @Bindable var vm = viewModel
        ZStack(alignment: .top) {
            Theme.Colors.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 0) {
                    header
                        .padding(.horizontal, 20)
                        .padding(.top, 14)
                        .padding(.bottom, 10)
                    feed
                }
            }
            if let error = viewModel.error {
                statusBanner(message: error, isError: true)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .padding(.top, 8)
            }
            if let success = viewModel.successMessage {
                statusBanner(message: success, isError: false)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .padding(.top, 8)
            }
        }
        .task { await viewModel.load() }
        .animation(.easeInOut(duration: 0.25), value: viewModel.error)
        .animation(.easeInOut(duration: 0.25), value: viewModel.successMessage)
        .alert("Delete Account", isPresented: $vm.showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                Task { await viewModel.deleteAccount() }
            }
        } message: {
            Text("This will permanently delete your account and all data. This cannot be undone.")
        }
        .sheet(isPresented: $vm.showChangelog) {
            ChangelogView()
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Text("Settings.")
                .font(Theme.Typography.headingLarge())
                .fontWeight(.heavy)
                .foregroundColor(Theme.Colors.textPrimary)
            Spacer()
            Text(Date(), format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
        }
    }

    // MARK: - Feed

    private var feed: some View {
        VStack(spacing: 0) {
            accountSection
            subscriptionSection
            notificationsSection
            preferencesSection
            supportSection
            legalSection
            dangerSection
            versionFooter
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    // MARK: - Account

    private var accountSection: some View {
        VStack(spacing: 0) {
            sectionLabel("Account")
            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    Circle()
                        .fill(Theme.Colors.background)
                        .frame(width: 54, height: 54)
                        .overlay(
                            Text(viewModel.userEmail.prefix(1).uppercased())
                                .font(Theme.Typography.displaySmall())
                                .foregroundColor(Theme.Colors.accent)
                        )
                        .overlay(Circle().stroke(Theme.Colors.accent, lineWidth: 2))
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text(viewModel.userEmail.components(separatedBy: "@").first ?? "Account")
                                .font(Theme.Typography.headingMedium())
                                .foregroundColor(Theme.Colors.textPrimary)
                            if viewModel.isPro {
                                Text("PRO")
                                    .font(.system(size: 9, weight: .black))
                                    .kerning(1)
                                    .foregroundColor(Theme.Colors.background)
                                    .padding(.leading, 8)
                                    .padding(.trailing, 7)
                                    .padding(.vertical, 3)
                                    .background(Theme.Colors.accent)
                                    .clipShape(Capsule())
                            }
                        }
                        Text(viewModel.userEmail)
                            .font(Theme.Typography.label())
                            .foregroundColor(Theme.Colors.accentDim)
                    }
                    Spacer()
                }
                .padding(.bottom, 18)
                Divider().background(Theme.Colors.divider)
                settingsRow(label: "Sign Out", tint: Theme.Colors.textSecondary, showChevron: false) {
                    Task { await viewModel.signOut() }
                }
            }
            .padding(20)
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
                    .stroke(Theme.Colors.border, lineWidth: 1)
            )
        }
    }

    // MARK: - Subscription

    private var subscriptionSection: some View {
        VStack(spacing: 0) {
            sectionLabel("Subscription")
            VStack(spacing: 0) {
                HStack {
                    Text("Renewal")
                        .font(Theme.Typography.bodyMedium())
                        .foregroundColor(Theme.Colors.textSecondary)
                    Spacer()
                    Text(viewModel.renewalDateString)
                        .font(Theme.Typography.bodySmall())
                        .foregroundColor(Theme.Colors.textTertiary)
                }
                .padding(.vertical, 16)
                Divider().background(Theme.Colors.divider)
                settingsRow(label: "Restore Purchases", tint: Theme.Colors.textSecondary, showChevron: false) {
                    Task { await viewModel.restorePurchases() }
                }
            }
            .padding(.horizontal, 20)
            .background(Theme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        }
    }

    // MARK: - Notifications

    private var notificationsSection: some View {
        VStack(spacing: 0) {
            sectionLabel("Notifications")
            VStack(spacing: 0) {
                HStack {
                    Button {
                        if viewModel.morningEnabled {
                            viewModel.showMorningPicker = true
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Morning Reminder")
                                .font(Theme.Typography.bodyMedium())
                                .foregroundColor(Theme.Colors.textSecondary)
                            if viewModel.morningEnabled {
                                Text(Self.timeFormatter.string(from: viewModel.morningTime))
                                    .font(Theme.Typography.caption())
                                    .foregroundColor(Theme.Colors.textTertiary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { viewModel.morningEnabled },
                        set: { viewModel.setMorningEnabled($0) }
                    ))
                    .tint(Theme.Colors.accent)
                    .labelsHidden()
                }
                .padding(.vertical, 14)
                .sheet(isPresented: Binding(
                    get: { viewModel.showMorningPicker },
                    set: { viewModel.showMorningPicker = $0 }
                )) {
                    timePicker(
                        title: "Morning Reminder",
                        selection: Binding(
                            get: { viewModel.morningTime },
                            set: { viewModel.setMorningTime($0) }
                        ),
                        isPresented: Binding(
                            get: { viewModel.showMorningPicker },
                            set: { viewModel.showMorningPicker = $0 }
                        )
                    )
                }

                Divider().background(Theme.Colors.divider)

                HStack {
                    Button {
                        if viewModel.eveningEnabled {
                            viewModel.showEveningPicker = true
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Evening Nudge")
                                .font(Theme.Typography.bodyMedium())
                                .foregroundColor(Theme.Colors.textSecondary)
                            if viewModel.eveningEnabled {
                                Text(Self.timeFormatter.string(from: viewModel.eveningTime))
                                    .font(Theme.Typography.caption())
                                    .foregroundColor(Theme.Colors.textTertiary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { viewModel.eveningEnabled },
                        set: { viewModel.setEveningEnabled($0) }
                    ))
                    .tint(Theme.Colors.accent)
                    .labelsHidden()
                }
                .padding(.vertical, 14)
                .sheet(isPresented: Binding(
                    get: { viewModel.showEveningPicker },
                    set: { viewModel.showEveningPicker = $0 }
                )) {
                    timePicker(
                        title: "Evening Nudge",
                        selection: Binding(
                            get: { viewModel.eveningTime },
                            set: { viewModel.setEveningTime($0) }
                        ),
                        isPresented: Binding(
                            get: { viewModel.showEveningPicker },
                            set: { viewModel.showEveningPicker = $0 }
                        )
                    )
                }

                Divider().background(Theme.Colors.divider)

                settingsChevronRow(
                    label: "Notification Settings",
                    subtitle: "Manage in iOS Settings"
                ) {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
            }
            .padding(.horizontal, 20)
            .background(Theme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        }
    }

    // MARK: - Preferences

    private var preferencesSection: some View {
        VStack(spacing: 0) {
            sectionLabel("Preferences")
            VStack(spacing: 0) {
                HStack {
                    Text("Haptic Feedback")
                        .font(Theme.Typography.bodyMedium())
                        .foregroundColor(Theme.Colors.textSecondary)
                    Spacer()
                    Toggle("", isOn: $hapticFeedbackEnabled)
                        .tint(Theme.Colors.accent)
                        .labelsHidden()
                }
                .padding(.vertical, 16)
                Divider().background(Theme.Colors.divider)
                HStack {
                    Text("Dark Mode")
                        .font(Theme.Typography.bodyMedium())
                        .foregroundColor(Theme.Colors.textSecondary)
                    Spacer()
                    Text("Always On")
                        .font(Theme.Typography.bodySmall())
                        .foregroundColor(Theme.Colors.textTertiary)
                }
                .padding(.vertical, 16)
                Divider().background(Theme.Colors.divider)
                settingsRow(label: "Rate Ascend AI", tint: Theme.Colors.textSecondary, showChevron: false) {
                    if let scene = UIApplication.shared.connectedScenes
                        .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene {
                        SKStoreReviewController.requestReview(in: scene)
                    }
                }
            }
            .padding(.horizontal, 20)
            .background(Theme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        }
    }

    // MARK: - Support

    private var supportSection: some View {
        VStack(spacing: 0) {
            sectionLabel("Support")
            VStack(spacing: 0) {
                settingsRow(label: "Share Feedback", tint: Theme.Colors.textSecondary) {
                    if let url = URL(string: "mailto:\(feedbackEmail)?subject=Ascend%20AI%20Feedback") {
                        openURL(url)
                    }
                }
                Divider().background(Theme.Colors.divider)
                settingsRow(label: "Help & FAQ", tint: Theme.Colors.textSecondary) {
                    openURL(faqURL)
                }
                Divider().background(Theme.Colors.divider)
                settingsChevronRow(
                    label: "What's New",
                    subtitle: "v\(appVersion) · Apr 13, 2026"
                ) {
                    viewModel.showChangelog = true
                }
            }
            .padding(.horizontal, 20)
            .background(Theme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        }
    }

    // MARK: - Legal

    private var legalSection: some View {
        VStack(spacing: 0) {
            sectionLabel("Legal")
            VStack(spacing: 0) {
                settingsRow(label: "Privacy Policy", tint: Theme.Colors.textSecondary) {
                    openURL(privacyURL)
                }
                Divider().background(Theme.Colors.divider)
                settingsRow(label: "Terms of Service", tint: Theme.Colors.textSecondary) {
                    openURL(tosURL)
                }
            }
            .padding(.horizontal, 20)
            .background(Theme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        }
    }

    // MARK: - Danger Zone

    private var dangerSection: some View {
        VStack(spacing: 0) {
            sectionLabel("Danger Zone")
            VStack(spacing: 0) {
                settingsRow(label: "Delete Account", tint: Theme.Colors.error, showChevron: false) {
                    viewModel.showDeleteConfirmation = true
                }
            }
            .padding(.horizontal, 20)
            .background(Theme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        }
    }

    // MARK: - Version Footer

    private var versionFooter: some View {
        Text("Ascend AI · v\(appVersion)")
            .font(Theme.Typography.caption())
            .foregroundColor(Theme.Colors.textTertiary.opacity(0.5))
            .padding(.top, 20)
            .padding(.bottom, 8)
    }

    // MARK: - Reusable Components

    private func sectionLabel(_ text: String) -> some View {
        HStack {
            Text(text.uppercased())
                .font(Theme.Typography.caption())
                .fontWeight(.semibold)
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(1.8)
            Spacer()
        }
        .padding(.horizontal, 4)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }

    private func settingsRow(label: String, tint: Color, showChevron: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(label)
                    .font(Theme.Typography.bodyMedium())
                    .foregroundColor(tint)
                Spacer()
                if showChevron {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Theme.Colors.textTertiary)
                }
            }
            .padding(.vertical, 16)
        }
        .buttonStyle(.plain)
    }

    private func settingsChevronRow(label: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(label)
                        .font(Theme.Typography.bodyMedium())
                        .foregroundColor(Theme.Colors.textSecondary)
                    Text(subtitle)
                        .font(Theme.Typography.caption())
                        .foregroundColor(Theme.Colors.textTertiary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Theme.Colors.textTertiary)
            }
            .padding(.vertical, 16)
        }
        .buttonStyle(.plain)
    }

    private func timePicker(title: String, selection: Binding<Date>, isPresented: Binding<Bool>) -> some View {
        NavigationStack {
            ZStack {
                Theme.Colors.background.ignoresSafeArea()
                DatePicker("", selection: selection, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .colorScheme(.dark)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { isPresented.wrappedValue = false }
                        .foregroundColor(Theme.Colors.accent)
                }
            }
        }
        .presentationDetents([.height(280)])
        .presentationDragIndicator(.visible)
    }

    private func statusBanner(message: String, isError: Bool) -> some View {
        Text(message)
            .font(Theme.Typography.caption())
            .foregroundColor(Theme.Colors.textPrimary)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(isError ? Theme.Colors.error.opacity(0.85) : Theme.Colors.success.opacity(0.85))
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.small))
            .padding(.horizontal, 20)
    }
}

#Preview {
    let vm = SettingsViewModel()
    vm.userEmail = "levi@ascendyourself.com"
    vm.isPro = true
    vm.renewalDateString = "May 13, 2026"
    return SettingsView()
        .environment(vm)
}
