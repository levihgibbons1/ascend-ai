# Settings Screen Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a fully functional Settings screen with account info, PRO badge, subscription status, notifications, preferences, support, changelog, and account deletion.

**Architecture:** MVVM — `SettingsViewModel` owns all async logic (sign out, delete account, restore purchases, email + subscription fetch); `SettingsView` is a thin scroll feed matching the Dashboard card pattern; `ChangelogView` is a standalone static sheet.

**Tech Stack:** SwiftUI iOS 17+, `@Observable`, RevenueCat (`Purchases`), Supabase (`SupabaseService`), `AuthService`, `PurchaseService`, `@AppStorage`, `SKStoreReviewController`

---

## File Map

| File | Action | Responsibility |
|------|--------|----------------|
| `Ascend AI/Ascend AI/Services/AuthService.swift` | Modify | Add `currentUserEmail` async property |
| `Ascend AI/Ascend AI/ViewModels/SettingsViewModel.swift` | Create | All async state and operations |
| `Ascend AI/Ascend AI/Views/Settings/ChangelogView.swift` | Create | Static changelog sheet |
| `Ascend AI/Ascend AI/Views/Settings/SettingsView.swift` | Replace | Full settings UI |
| `Ascend AI/Ascend AI/ContentView.swift` | Modify | Inject `SettingsViewModel` into tab environment |

---

### Task 1: Add email access to AuthService

**Files:**
- Modify: `Ascend AI/Ascend AI/Services/AuthService.swift`

- [ ] **Step 1: Add `currentUserEmail` after the existing `currentUserId` property (after line 17)**

```swift
var currentUserEmail: String? {
    get async {
        guard let session = try? await SupabaseService.shared.client.auth.session else {
            return nil
        }
        return session.user.email
    }
}
```

- [ ] **Step 2: Build (Cmd+B in Xcode)**

Expected: Build succeeds, no errors.

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI/Services/AuthService.swift"
git commit -m "feat: add currentUserEmail to AuthService"
```

---

### Task 2: Create SettingsViewModel

**Files:**
- Create: `Ascend AI/Ascend AI/ViewModels/SettingsViewModel.swift`

- [ ] **Step 1: Create the file**

```swift
import Foundation
import RevenueCat

@Observable
final class SettingsViewModel {
    var userEmail: String = ""
    var isPro: Bool = false
    var renewalDateString: String = "—"
    var isLoading: Bool = false
    var error: String? = nil
    var successMessage: String? = nil
    var showDeleteConfirmation: Bool = false
    var showChangelog: Bool = false

    func load() async {
        isPro = PurchaseService.shared.isPro
        if let email = await AuthService.shared.currentUserEmail {
            userEmail = email
        }
        if let info = try? await Purchases.shared.customerInfo(),
           let expDate = info.latestExpirationDate {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            renewalDateString = formatter.string(from: expDate)
        }
    }

    func signOut() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await AuthService.shared.signOut()
            try? await PurchaseService.shared.logOut()
            UserDefaults.standard.set(false, forKey: "onboardingComplete")
        } catch {
            self.error = error.localizedDescription
        }
    }

    func restorePurchases() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await PurchaseService.shared.restorePurchases()
            isPro = PurchaseService.shared.isPro
            successMessage = "Purchases restored successfully."
        } catch {
            self.error = error.localizedDescription
        }
    }

    func deleteAccount() async {
        isLoading = true
        defer { isLoading = false }
        do {
            guard let userId = await AuthService.shared.currentUserId else { return }
            let client = SupabaseService.shared.client
            try await client.from("tasks").delete().eq("user_id", value: userId.uuidString).execute()
            try await client.from("analyses").delete().eq("user_id", value: userId.uuidString).execute()
            try await client.from("routines").delete().eq("user_id", value: userId.uuidString).execute()
            try await client.from("users").delete().eq("id", value: userId.uuidString).execute()
            try await AuthService.shared.signOut()
            try? await PurchaseService.shared.logOut()
            UserDefaults.standard.set(false, forKey: "onboardingComplete")
        } catch {
            self.error = error.localizedDescription
        }
    }
}
```

- [ ] **Step 2: Build (Cmd+B)**

Expected: Build succeeds, no errors.

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI/ViewModels/SettingsViewModel.swift"
git commit -m "feat: add SettingsViewModel with sign out, restore purchases, and delete account"
```

---

### Task 3: Create ChangelogView

**Files:**
- Create: `Ascend AI/Ascend AI/Views/Settings/ChangelogView.swift`

- [ ] **Step 1: Create the file**

```swift
import SwiftUI

private struct ChangelogEntry {
    let version: String
    let date: String
    let notes: [String]
}

private let changelogEntries: [ChangelogEntry] = [
    ChangelogEntry(
        version: "1.0.0",
        date: "Apr 13, 2026",
        notes: [
            "Initial launch",
            "AI-powered facial analysis using GPT-4o Vision",
            "Personalized daily improvement routines",
            "Progress tracking with streaks and history",
            "Achievement system with milestones",
            "Score sparkline and monthly trends"
        ]
    )
]

struct ChangelogView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 0) {
                    header
                    entriesFeed
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
        }
        .presentationDragIndicator(.visible)
    }

    private var header: some View {
        HStack {
            Text("What's New")
                .font(Theme.Typography.headingLarge())
                .fontWeight(.heavy)
                .foregroundColor(Theme.Colors.textPrimary)
            Spacer()
            Button(action: { dismiss() }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 24))
                    .foregroundColor(Theme.Colors.textTertiary)
            }
        }
        .padding(.top, 20)
        .padding(.bottom, 24)
    }

    private var entriesFeed: some View {
        VStack(spacing: 16) {
            ForEach(changelogEntries, id: \.version) { entry in
                entryCard(entry)
            }
        }
    }

    private func entryCard(_ entry: ChangelogEntry) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 10) {
                Text("v\(entry.version)")
                    .font(Theme.Typography.headingMedium())
                    .foregroundColor(Theme.Colors.textPrimary)
                Text(entry.date)
                    .font(Theme.Typography.caption())
                    .foregroundColor(Theme.Colors.textTertiary)
                    .padding(.top, 1)
            }
            VStack(alignment: .leading, spacing: 8) {
                ForEach(entry.notes, id: \.self) { note in
                    HStack(alignment: .top, spacing: 10) {
                        Text("✦")
                            .font(Theme.Typography.bodySmall())
                            .foregroundColor(Theme.Colors.accent)
                        Text(note)
                            .font(Theme.Typography.bodySmall())
                            .foregroundColor(Theme.Colors.textSecondary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Theme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
    }
}

#Preview {
    ChangelogView()
}
```

- [ ] **Step 2: Build (Cmd+B)**

Expected: Build succeeds. `#Preview` renders dark sheet with v1.0.0 entry and gold `✦` bullets.

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI/Views/Settings/ChangelogView.swift"
git commit -m "feat: add ChangelogView static sheet"
```

---

### Task 4: Build SettingsView

**Files:**
- Replace: `Ascend AI/Ascend AI/Views/Settings/SettingsView.swift`

- [ ] **Step 1: Replace the stub with the full implementation**

```swift
import SwiftUI
import StoreKit

struct SettingsView: View {
    @Environment(SettingsViewModel.self) private var viewModel
    @Environment(\.openURL) private var openURL
    @AppStorage("hapticFeedbackEnabled") private var hapticFeedbackEnabled: Bool = true

    private let privacyURL = URL(string: "https://ascendai.app/privacy")!
    private let tosURL = URL(string: "https://ascendai.app/terms")!
    private let faqURL = URL(string: "https://ascendai.app/faq")!
    private let feedbackEmail = "support@ascendai.app"

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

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
                                .font(.system(size: 21, weight: .bold))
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
                            .font(.system(size: 12))
                            .foregroundColor(Theme.Colors.accentDim)
                    }
                    Spacer()
                }
                .padding(.bottom, 18)
                Divider().background(Theme.Colors.divider)
                settingsRow(label: "Sign Out", tint: Theme.Colors.textSecondary) {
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
                settingsRow(label: "Restore Purchases", tint: Theme.Colors.textSecondary) {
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
                settingsChevronRow(
                    label: "Notifications",
                    subtitle: "Reminders, alerts & updates"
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
                settingsRow(label: "Rate Ascend AI", tint: Theme.Colors.textSecondary) {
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
                settingsRow(label: "Delete Account", tint: Theme.Colors.error) {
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

    private func settingsRow(label: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(label)
                    .font(Theme.Typography.bodyMedium())
                    .foregroundColor(tint)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Theme.Colors.textTertiary)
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
    vm.userEmail = "levi@ascendai.app"
    vm.isPro = true
    vm.renewalDateString = "May 13, 2026"
    return SettingsView()
        .environment(vm)
}
```

- [ ] **Step 2: Build (Cmd+B)**

Expected: Build succeeds. `#Preview` renders the full settings screen with all sections, gold hero card, PRO pill, and correct spacing.

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI/Views/Settings/SettingsView.swift"
git commit -m "feat: implement full SettingsView"
```

---

### Task 5: Wire up ContentView

**Files:**
- Modify: `Ascend AI/Ascend AI/ContentView.swift`

- [ ] **Step 1: Add `settingsViewModel` state and inject into the Settings tab**

Replace the full contents of `ContentView.swift`:

```swift
import SwiftUI

struct ContentView: View {
    @AppStorage("onboardingComplete") private var onboardingComplete = false
    @State private var viewModel = DashboardViewModel()
    @State private var progressViewModel = ProgressViewModel()
    @State private var settingsViewModel = SettingsViewModel()

    var body: some View {
        if onboardingComplete {
            TabView {
                DashboardView()
                    .tabItem {
                        Label("Home", systemImage: "house")
                    }
                ProgressScreenView()
                    .environment(progressViewModel)
                    .tabItem {
                        Label("Progress", systemImage: "chart.line.uptrend.xyaxis")
                    }
                SettingsView()
                    .environment(settingsViewModel)
                    .tabItem {
                        Label("Settings", systemImage: "gearshape")
                    }
            }
            .tint(Theme.Colors.accent)
            .environment(viewModel)
        } else {
            OnboardingCoordinator()
        }
    }
}

#Preview {
    ContentView()
}
```

- [ ] **Step 2: Build and run on iPhone 15 Pro simulator (Cmd+R)**

Expected:
- Settings tab shows full screen with all sections
- Gold gradient hero card renders at top with PRO pill next to username
- Subscription shows renewal date placeholder "—" (no real auth session in preview)
- Tapping "What's New" presents the changelog sheet
- Tapping "Delete Account" shows the confirmation alert
- Tapping "Notifications" opens iOS Settings URL
- No build errors or runtime crashes

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI/ContentView.swift"
git commit -m "feat: inject SettingsViewModel and wire Settings tab"
```
