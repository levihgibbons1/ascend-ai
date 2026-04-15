# Notifications Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add local push notifications (daily task reminder, evening streak nudge, re-scan ready alert) with a custom permission onboarding screen and configurable times in Settings.

**Architecture:** A `NotificationService` singleton centralizes all scheduling, preference storage (UserDefaults), and cancellation. A new onboarding step (step 13) prompts for permission after the score reveal. Settings expands the existing notifications section with toggles and time pickers.

**Tech Stack:** Swift/SwiftUI, iOS 17+, `UserNotifications` framework, `UNUserNotificationCenter`, `UNCalendarNotificationTrigger`, `UserDefaults`

---

## File Map

| File | Action |
|------|--------|
| `Ascend AI/Ascend AI/Services/NotificationService.swift` | **Create** — singleton, all scheduling/permission/prefs |
| `Ascend AI/Ascend AI/Views/Onboarding/NotificationPermissionView.swift` | **Create** — onboarding step 13 UI |
| `Ascend AI/Ascend AI/Views/Onboarding/OnboardingCoordinator.swift` | **Modify** — add step 13, update step clamp |
| `Ascend AI/Ascend AI/ViewModels/DashboardViewModel.swift` | **Modify** — call `scheduleRescanReminder` in `load()` |
| `Ascend AI/Ascend AI/App/AscendAIApp.swift` | **Modify** — call `rescheduleIfNeeded()` in `.task` |
| `Ascend AI/Ascend AI/ViewModels/SettingsViewModel.swift` | **Modify** — add notification preference state |
| `Ascend AI/Ascend AI/Views/Settings/SettingsView.swift` | **Modify** — expand notifications section |

---

## Task 1: NotificationService

**Files:**
- Create: `Ascend AI/Ascend AI/Services/NotificationService.swift`

- [ ] **Step 1: Create the file**

```swift
import Foundation
import UserNotifications

final class NotificationService {
    static let shared = NotificationService()
    private let center = UNUserNotificationCenter.current()

    private init() {}

    // MARK: - Permission

    func requestPermission() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    // MARK: - Preferences (UserDefaults)

    var morningEnabled: Bool {
        get { UserDefaults.standard.object(forKey: "ascend.morningEnabled") as? Bool ?? true }
        set {
            UserDefaults.standard.set(newValue, forKey: "ascend.morningEnabled")
            if newValue { scheduleDailyReminder() } else {
                center.removePendingNotificationRequests(withIdentifiers: ["ascend.morning"])
            }
        }
    }

    var eveningEnabled: Bool {
        get { UserDefaults.standard.object(forKey: "ascend.eveningEnabled") as? Bool ?? true }
        set {
            UserDefaults.standard.set(newValue, forKey: "ascend.eveningEnabled")
            if newValue { scheduleEveningNudge() } else {
                center.removePendingNotificationRequests(withIdentifiers: ["ascend.evening"])
            }
        }
    }

    private var morningHour: Int {
        get { UserDefaults.standard.object(forKey: "ascend.morningHour") as? Int ?? 8 }
        set { UserDefaults.standard.set(newValue, forKey: "ascend.morningHour") }
    }

    private var morningMinute: Int {
        get { UserDefaults.standard.object(forKey: "ascend.morningMinute") as? Int ?? 0 }
        set { UserDefaults.standard.set(newValue, forKey: "ascend.morningMinute") }
    }

    private var eveningHour: Int {
        get { UserDefaults.standard.object(forKey: "ascend.eveningHour") as? Int ?? 20 }
        set { UserDefaults.standard.set(newValue, forKey: "ascend.eveningHour") }
    }

    private var eveningMinute: Int {
        get { UserDefaults.standard.object(forKey: "ascend.eveningMinute") as? Int ?? 0 }
        set { UserDefaults.standard.set(newValue, forKey: "ascend.eveningMinute") }
    }

    // Date bindings for time pickers — extract/store hour+minute only
    var morningDate: Date {
        get {
            Calendar.current.date(bySettingHour: morningHour, minute: morningMinute, second: 0, of: Date()) ?? Date()
        }
        set {
            let c = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            morningHour = c.hour ?? 8
            morningMinute = c.minute ?? 0
            if morningEnabled { scheduleDailyReminder() }
        }
    }

    var eveningDate: Date {
        get {
            Calendar.current.date(bySettingHour: eveningHour, minute: eveningMinute, second: 0, of: Date()) ?? Date()
        }
        set {
            let c = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            eveningHour = c.hour ?? 20
            eveningMinute = c.minute ?? 0
            if eveningEnabled { scheduleEveningNudge() }
        }
    }

    // MARK: - Scheduling

    func scheduleDailyReminder() {
        center.removePendingNotificationRequests(withIdentifiers: ["ascend.morning"])
        guard morningEnabled else { return }
        let content = UNMutableNotificationContent()
        content.title = "Rise and grind."
        content.body = "Complete today's routine — don't break your streak."
        content.sound = .default
        var components = DateComponents()
        components.hour = morningHour
        components.minute = morningMinute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        center.add(UNNotificationRequest(identifier: "ascend.morning", content: content, trigger: trigger))
    }

    func scheduleEveningNudge() {
        center.removePendingNotificationRequests(withIdentifiers: ["ascend.evening"])
        guard eveningEnabled else { return }
        let content = UNMutableNotificationContent()
        content.title = "Don't break your streak."
        content.body = "Finish today's tasks before midnight."
        content.sound = .default
        var components = DateComponents()
        components.hour = eveningHour
        components.minute = eveningMinute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        center.add(UNNotificationRequest(identifier: "ascend.evening", content: content, trigger: trigger))
    }

    func scheduleRescanReminder(from analysisDate: Date) {
        center.removePendingNotificationRequests(withIdentifiers: ["ascend.rescan"])
        guard let fireDate = Calendar.current.date(byAdding: .day, value: 7, to: analysisDate),
              fireDate > Date() else { return }
        let content = UNMutableNotificationContent()
        content.title = "Your re-analysis is ready."
        content.body = "7 days have passed. Let's see your progress."
        content.sound = .default
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        center.add(UNNotificationRequest(identifier: "ascend.rescan", content: content, trigger: trigger))
    }

    func rescheduleIfNeeded() async {
        let pending = await center.pendingNotificationRequests()
        let ids = Set(pending.map { $0.identifier })
        if morningEnabled && !ids.contains("ascend.morning") { scheduleDailyReminder() }
        if eveningEnabled && !ids.contains("ascend.evening") { scheduleEveningNudge() }
    }

    // MARK: - Cancellation

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }
}
```

- [ ] **Step 2: Build to verify**

In Xcode: `Cmd+B`. Expected: builds with zero errors. Fix any import or syntax issues before continuing.

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI/Services/NotificationService.swift"
git commit -m "feat: add NotificationService singleton for local notifications"
```

---

## Task 2: Info.plist — Usage Description

**Files:**
- Modify: Xcode target Info settings (adds key to generated Info.plist)

- [ ] **Step 1: Add NSUserNotificationsUsageDescription**

In Xcode:
1. Select the `Ascend AI` target in the project navigator
2. Open the **Info** tab
3. Under **Custom iOS Target Properties**, click `+`
4. Add key: `NSUserNotificationsUsageDescription`
5. Type: `String`
6. Value: `Ascend AI uses notifications to remind you to complete your daily routine and alert you when your re-analysis is ready.`

- [ ] **Step 2: Build to verify**

`Cmd+B`. Expected: builds clean.

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI.xcodeproj/project.pbxproj"
git commit -m "feat: add NSUserNotificationsUsageDescription to Info.plist"
```

---

## Task 3: NotificationPermissionView

**Files:**
- Create: `Ascend AI/Ascend AI/Views/Onboarding/NotificationPermissionView.swift`

- [ ] **Step 1: Create the file**

```swift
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
```

- [ ] **Step 2: Build and preview**

`Cmd+B`, then open the Preview canvas to verify the screen renders correctly. Expected: dark background, gold bell icon centered, two buttons at the bottom.

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI/Views/Onboarding/NotificationPermissionView.swift"
git commit -m "feat: add NotificationPermissionView onboarding screen"
```

---

## Task 4: OnboardingCoordinator — Wire Step 13

**Files:**
- Modify: `Ascend AI/Ascend AI/Views/Onboarding/OnboardingCoordinator.swift`

Current state: 12 steps. Step 12 is `AnalysisRevealView` with `onNext: complete`. `complete()` sets `onboardingComplete = true`. `next()` clamps to 12.

- [ ] **Step 1: Update the coordinator**

Replace the entire file with:

```swift
import SwiftUI

struct OnboardingCoordinator: View {
    @State private var step: Int = 1
    @State private var vm = OnboardingViewModel()
    @State private var analysisVm = AnalysisViewModel()
    @State private var goingForward = true
    @AppStorage("onboardingComplete") private var onboardingComplete = false

    var body: some View {
        ZStack {
            currentView
                .id(step)
                .transition(.asymmetric(
                    insertion: .move(edge: goingForward ? .trailing : .leading),
                    removal: .move(edge: goingForward ? .leading : .trailing)
                ))
        }
        .animation(.easeInOut(duration: 0.3), value: step)
    }

    @ViewBuilder
    private var currentView: some View {
        switch step {
        case 1:
            WelcomeView(onNext: next)
        case 2:
            QuizStruggleView(vm: vm, onNext: next, onBack: back)
        case 3:
            QuizGoalView(vm: vm, onNext: next, onBack: back)
        case 4:
            QuizRatingView(vm: vm, onNext: next, onBack: back)
        case 5:
            PainLooksGapView(onNext: next, onBack: back)
        case 6:
            PainFirstImpressionsView(onNext: next, onBack: back)
        case 7:
            PainAttractionInequalityView(onNext: next, onBack: back)
        case 8:
            FeaturesView(onNext: next)
        case 9:
            PlanPreviewView(onNext: next)
        case 10:
            PaywallView(onComplete: next)
        case 11:
            SelfieUploadView(vm: vm, analysisVm: analysisVm, onNext: next, onBack: back)
        case 12:
            AnalysisRevealView(analysisVm: analysisVm, onNext: next, onBack: back)
        case 13:
            NotificationPermissionView(onNext: complete)
        default:
            WelcomeView(onNext: next)
        }
    }

    private func next() {
        goingForward = true
        withAnimation(.easeInOut(duration: 0.3)) {
            step = min(step + 1, 13)
        }
    }

    private func back() {
        goingForward = false
        withAnimation(.easeInOut(duration: 0.3)) {
            step = max(step - 1, 1)
        }
    }

    private func complete() {
        onboardingComplete = true
    }
}
```

Key changes:
- `case 12`: `AnalysisRevealView` now uses `onNext: next` (not `complete`)
- `case 13`: New `NotificationPermissionView(onNext: complete)`
- `next()` clamp: `min(step + 1, 13)`

- [ ] **Step 2: Build to verify**

`Cmd+B`. Expected: zero errors.

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI/Views/Onboarding/OnboardingCoordinator.swift"
git commit -m "feat: add notification permission step (13) to onboarding flow"
```

---

## Task 5: DashboardViewModel — Schedule Rescan on Load

**Files:**
- Modify: `Ascend AI/Ascend AI/ViewModels/DashboardViewModel.swift`

- [ ] **Step 1: Read the current load() function**

Open `DashboardViewModel.swift` and find the `load()` function. It fetches `scoreHistory` from Supabase. Add the `scheduleRescanReminder` call after the fetch succeeds.

- [ ] **Step 2: Add the call**

In `load()`, after the line that populates `scoreHistory`, add:

```swift
if let latest = scoreHistory.first {
    NotificationService.shared.scheduleRescanReminder(from: latest.createdAt)
}
```

The full `load()` function should end up looking like (find the exact location by locating where `scoreHistory =` is assigned and add immediately after):

```swift
// after: self.scoreHistory = analyses
if let latest = scoreHistory.first {
    NotificationService.shared.scheduleRescanReminder(from: latest.createdAt)
}
```

- [ ] **Step 3: Build to verify**

`Cmd+B`. Expected: zero errors.

- [ ] **Step 4: Commit**

```bash
git add "Ascend AI/Ascend AI/ViewModels/DashboardViewModel.swift"
git commit -m "feat: schedule rescan reminder on dashboard load"
```

---

## Task 6: AscendAIApp — Reschedule on Launch

**Files:**
- Modify: `Ascend AI/Ascend AI/App/AscendAIApp.swift`

- [ ] **Step 1: Add rescheduleIfNeeded to the app's task**

Replace the current `AscendAIApp.swift` with:

```swift
import SwiftUI
import RevenueCat

@main
struct AscendAIApp: App {
    @State private var purchaseService = PurchaseService.shared
    @AppStorage("onboardingComplete") private var onboardingComplete = false

    init() {
        PurchaseService.shared.configure()
        configureAppearance()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(purchaseService)
                .task {
                    await purchaseService.refreshStatus()
                    if onboardingComplete {
                        await NotificationService.shared.rescheduleIfNeeded()
                    }
                }
        }
    }

    private func configureAppearance() {
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithTransparentBackground()
        navAppearance.backgroundColor = .clear
        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance

        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithOpaqueBackground()
        tabAppearance.backgroundColor = UIColor(red: 0x0A/255.0, green: 0x0A/255.0, blue: 0x0A/255.0, alpha: 1)
        UITabBar.appearance().standardAppearance = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance
    }
}
```

- [ ] **Step 2: Build to verify**

`Cmd+B`. Expected: zero errors.

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI/App/AscendAIApp.swift"
git commit -m "feat: reschedule missing notifications on app launch"
```

---

## Task 7: SettingsViewModel — Notification Preference State

**Files:**
- Modify: `Ascend AI/Ascend AI/ViewModels/SettingsViewModel.swift`

- [ ] **Step 1: Add notification state and sync methods**

Add the following properties and methods to `SettingsViewModel` (insert after the existing `showChangelog` property and before `func load()`):

```swift
// Notification preferences — initialized from NotificationService
var morningEnabled: Bool = NotificationService.shared.morningEnabled
var eveningEnabled: Bool = NotificationService.shared.eveningEnabled
var morningTime: Date = NotificationService.shared.morningDate
var eveningTime: Date = NotificationService.shared.eveningDate
var showMorningPicker: Bool = false
var showEveningPicker: Bool = false

func setMorningEnabled(_ value: Bool) {
    morningEnabled = value
    NotificationService.shared.morningEnabled = value
}

func setEveningEnabled(_ value: Bool) {
    eveningEnabled = value
    NotificationService.shared.eveningEnabled = value
}

func setMorningTime(_ date: Date) {
    morningTime = date
    NotificationService.shared.morningDate = date
}

func setEveningTime(_ date: Date) {
    eveningTime = date
    NotificationService.shared.eveningDate = date
}
```

- [ ] **Step 2: Add cancelAll to signOut and deleteAccount**

In `signOut()`, add before `try await AuthService.shared.signOut()`:
```swift
NotificationService.shared.cancelAll()
```

In `deleteAccount()`, add before `try await AuthService.shared.signOut()`:
```swift
NotificationService.shared.cancelAll()
```

- [ ] **Step 3: Build to verify**

`Cmd+B`. Expected: zero errors.

- [ ] **Step 4: Commit**

```bash
git add "Ascend AI/Ascend AI/ViewModels/SettingsViewModel.swift"
git commit -m "feat: add notification preference state to SettingsViewModel"
```

---

## Task 8: SettingsView — Expanded Notifications Section

**Files:**
- Modify: `Ascend AI/Ascend AI/Views/Settings/SettingsView.swift`

- [ ] **Step 1: Add a time formatter helper**

Add a private computed property to `SettingsView` (alongside the existing `appVersion` property):

```swift
private let timeFormatter: DateFormatter = {
    let f = DateFormatter()
    f.timeStyle = .short
    f.dateStyle = .none
    return f
}()
```

- [ ] **Step 2: Replace notificationsSection**

Find the existing `notificationsSection` computed property (currently a single chevron row that opens iOS Settings) and replace it entirely with:

```swift
private var notificationsSection: some View {
    VStack(spacing: 0) {
        sectionLabel("Notifications")
        VStack(spacing: 0) {
            // Morning Reminder row
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Morning Reminder")
                        .font(Theme.Typography.bodyMedium())
                        .foregroundColor(Theme.Colors.textSecondary)
                    if viewModel.morningEnabled {
                        Text(timeFormatter.string(from: viewModel.morningTime))
                            .font(Theme.Typography.caption())
                            .foregroundColor(Theme.Colors.textTertiary)
                    }
                }
                Spacer()
                Toggle("", isOn: Binding(
                    get: { viewModel.morningEnabled },
                    set: { viewModel.setMorningEnabled($0) }
                ))
                .tint(Theme.Colors.accent)
                .labelsHidden()
            }
            .padding(.vertical, 14)
            .contentShape(Rectangle())
            .onTapGesture {
                if viewModel.morningEnabled {
                    viewModel.showMorningPicker = true
                }
            }

            Divider().background(Theme.Colors.divider)

            // Evening Nudge row
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Evening Nudge")
                        .font(Theme.Typography.bodyMedium())
                        .foregroundColor(Theme.Colors.textSecondary)
                    if viewModel.eveningEnabled {
                        Text(timeFormatter.string(from: viewModel.eveningTime))
                            .font(Theme.Typography.caption())
                            .foregroundColor(Theme.Colors.textTertiary)
                    }
                }
                Spacer()
                Toggle("", isOn: Binding(
                    get: { viewModel.eveningEnabled },
                    set: { viewModel.setEveningEnabled($0) }
                ))
                .tint(Theme.Colors.accent)
                .labelsHidden()
            }
            .padding(.vertical, 14)
            .contentShape(Rectangle())
            .onTapGesture {
                if viewModel.eveningEnabled {
                    viewModel.showEveningPicker = true
                }
            }

            Divider().background(Theme.Colors.divider)

            // iOS Settings link (preserved)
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
    }
}
```

- [ ] **Step 3: Add timePicker helper**

Add the following private helper function to `SettingsView` (alongside the existing helpers like `sectionLabel`, `settingsRow`):

```swift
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
```

- [ ] **Step 4: Build and verify in simulator**

`Cmd+R` on iPhone 15 Pro simulator. Navigate to Settings → Notifications section. Expected:
- Two rows: "Morning Reminder" (toggle on, time shown as "8:00 AM") and "Evening Nudge" (toggle on, time shown as "8:00 PM")
- Tapping a time row opens the wheel time picker sheet
- Toggling off removes the time subtitle and disables the row tap
- "Notification Settings" chevron row still present at the bottom

- [ ] **Step 5: Commit**

```bash
git add "Ascend AI/Ascend AI/Views/Settings/SettingsView.swift"
git commit -m "feat: expand notifications section with toggles and time pickers"
```

---

## Task 9: End-to-End Smoke Test

- [ ] **Step 1: Reset simulator state**

In Simulator: **Device → Erase All Content and Settings**. This clears `onboardingComplete`, UserDefaults, and notification permissions so you can test the full flow from scratch.

- [ ] **Step 2: Run and walk through onboarding**

`Cmd+R`. Complete onboarding through to the score reveal (step 12). Tap the CTA on AnalysisRevealView. Expected: slides to the `NotificationPermissionView` (step 13) — gold bell icon, "Never miss a day." headline.

- [ ] **Step 3: Grant permission**

Tap "Enable Notifications". Expected: iOS system permission dialog appears. Tap "Allow". Expected: `NotificationPermissionView` advances to dashboard (`onboardingComplete = true`).

- [ ] **Step 4: Verify notifications are scheduled**

In Xcode, pause at a breakpoint or add a temporary print to `scheduleDailyReminder()` and `scheduleEveningNudge()` to confirm they were called. Remove any debug prints before final archive.

- [ ] **Step 5: Verify Settings section**

Navigate to Settings tab. Confirm the Notifications section shows Morning Reminder and Evening Nudge rows with correct default times (8:00 AM / 8:00 PM).

- [ ] **Step 6: Test "Maybe Later" path**

Erase simulator again. Complete onboarding, tap "Maybe Later" on the permission screen. Expected: goes to dashboard without a system dialog. Settings section still shows toggles (notifications will silently fail to schedule until permission is granted — acceptable for v1).

- [ ] **Step 7: Final commit**

```bash
git add -A
git commit -m "chore: notifications feature complete — ready for App Store review"
```
