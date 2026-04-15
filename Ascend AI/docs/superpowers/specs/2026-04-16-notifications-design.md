# Ascend AI — Notifications Design

**Date:** 2026-04-16  
**Status:** Approved

---

## Overview

Add local push notifications to Ascend AI before App Store review. Three notification types: daily morning task reminder, evening streak nudge, and re-scan ready alert. Permission is requested via a custom onboarding screen inserted after the score reveal (step 12), before the app transitions to the dashboard. Users can configure reminder times in Settings.

---

## Architecture

**Approach:** `NotificationService` singleton + UserDefaults for preference storage.

Matches existing service layer pattern (`SupabaseService`, `AIService`, `AuthService`). All notification logic is centralized. UserDefaults is the correct tool for device-local preferences — no schema change required.

---

## NotificationService

New file: `Ascend AI/Services/NotificationService.swift`

Singleton (`NotificationService.shared`) with the following responsibilities:

### Permission
```
requestPermission() async -> Bool
```
Calls `UNUserNotificationCenter.requestAuthorization(options: [.alert, .sound, .badge])`. Returns granted/denied. Idempotent — safe to call multiple times.

### Scheduling

**Daily morning reminder** (`identifier: "ascend.morning"`)
- Fires every day at the user-set morning time (default: 8:00 AM)
- Content: "Rise and grind. Complete today's routine."
- Repeating `UNCalendarNotificationTrigger` on hour + minute components

**Evening streak nudge** (`identifier: "ascend.evening"`)
- Fires every day at the user-set evening time (default: 8:00 PM)
- Content: "Don't break your streak. Finish today's tasks."
- Repeating `UNCalendarNotificationTrigger` on hour + minute components

**Re-scan ready** (`identifier: "ascend.rescan"`)
- Fires once, exactly 7 days after the latest analysis `createdAt`
- Content: "Your 7-day re-analysis is ready. Let's see your progress."
- Non-repeating `UNCalendarNotificationTrigger`
- If `scheduleRescanReminder(from:)` is called again, it removes the existing pending request before scheduling the new one

### Rescheduling
```
rescheduleIfNeeded()
```
Called from `AscendAIApp.init()` when `onboardingComplete` is true. Fetches current pending notification identifiers from `UNUserNotificationCenter` and re-schedules any of `ascend.morning` / `ascend.evening` that are missing, using stored UserDefaults preferences. Does nothing if notifications are disabled or permission was denied.

### Cancellation
```
cancelAll()
```
Calls `UNUserNotificationCenter.removeAllPendingNotificationRequests()` and `removeAllDeliveredNotifications()`. Called on sign out and account deletion.

### Preference Storage (UserDefaults)
- `ascend.morningTime` — `Date` (encoded as `TimeInterval` of time-of-day seconds since midnight)
- `ascend.eveningTime` — `Date` (same encoding)
- `ascend.morningEnabled` — `Bool` (default `true`)
- `ascend.eveningEnabled` — `Bool` (default `true`)

Helpers on `NotificationService`:
- `var morningTime: Date` / `set`
- `var eveningTime: Date` / `set`
- `var morningEnabled: Bool` / `set`
- `var eveningEnabled: Bool` / `set`

Setters store to UserDefaults and immediately reschedule (or cancel) the affected notification.

---

## Onboarding — Notification Permission Screen

New file: `Ascend AI/Views/Onboarding/NotificationPermissionView.swift`

**Placement:** Step 13 in `OnboardingCoordinator` (after `AnalysisRevealView` at step 12). The `complete()` function moves to step 13. Step 13's `onNext` sets `onboardingComplete = true`.

**Max steps:** Update `next()` clamp from 12 → 13.

### UI
- Full dark background matching onboarding aesthetic
- Large bell icon (SF Symbol `bell.badge.fill`) in gold accent
- Headline: **"Never miss a day."**
- Subheadline: **"Get reminders to complete your routine and alerts when your re-analysis is ready."**
- Primary CTA button: **"Enable Notifications"** → calls `NotificationService.shared.requestPermission()`, then calls `onNext`
- Secondary text link below: **"Maybe Later"** → calls `onNext` without requesting permission
- No back button (forward-only step)

### Permission Timing
The system dialog fires when the user taps "Enable Notifications". If they deny, the app proceeds normally — they can always enable later via the Settings → Notifications row (which opens iOS Settings).

---

## Settings Integration

The existing `notificationsSection` in `SettingsView` currently shows a single row that opens iOS Settings. Replace this with an expandable in-app section.

### New rows (inside the existing card):

1. **Morning Reminder** — toggle on/off, tapping the row shows a `DatePicker` sheet (Wheel style, `.hourAndMinute` component, default 8:00 AM)
2. **Evening Nudge** — toggle on/off, tapping shows a `DatePicker` sheet (default 8:00 PM)
3. **Notification Settings** — chevron row at the bottom, opens iOS Settings URL (preserved from current implementation)

### SettingsViewModel additions
- `morningEnabled: Bool` — two-way binding to `NotificationService.shared.morningEnabled`
- `eveningEnabled: Bool` — two-way binding to `NotificationService.shared.eveningEnabled`
- `morningTime: Date` — two-way binding to `NotificationService.shared.morningTime`
- `eveningTime: Date` — two-way binding to `NotificationService.shared.eveningTime`
- `showMorningPicker: Bool` — controls DatePicker sheet
- `showEveningPicker: Bool` — controls DatePicker sheet

Toggling or changing a time immediately calls the relevant `NotificationService` setter, which reschedules in the background.

---

## Integration Points

### DashboardViewModel.load()
After fetching `scoreHistory`, call:
```swift
if let latest = scoreHistory.first {
    NotificationService.shared.scheduleRescanReminder(from: latest.createdAt)
}
```
This keeps the re-scan notification accurate whenever the dashboard refreshes (e.g., after a new analysis completes).

### SettingsViewModel.signOut() and deleteAccount()
Both already call cleanup. Add:
```swift
NotificationService.shared.cancelAll()
```
before the `AuthService.signOut()` call.

### App launch (AscendAIApp.swift)
On each launch, if `onboardingComplete` is true and notifications are enabled, reschedule daily reminders in case they were cleared (e.g., after OS update). Call from `init()`:
```swift
NotificationService.shared.rescheduleIfNeeded()
```
`rescheduleIfNeeded()` checks current pending requests and re-schedules any missing ones based on stored preferences.

---

## Onboarding Coordinator Changes

```
case 12: AnalysisRevealView — onNext calls next() (not complete())
case 13: NotificationPermissionView — onNext calls complete()
```

- `next()` clamp: `min(step + 1, 13)`
- `complete()` unchanged: sets `onboardingComplete = true`

---

## Files Changed / Created

| File | Action |
|------|--------|
| `Services/NotificationService.swift` | **Create** |
| `Views/Onboarding/NotificationPermissionView.swift` | **Create** |
| `Views/Onboarding/OnboardingCoordinator.swift` | **Modify** — add step 13, update clamp |
| `ViewModels/SettingsViewModel.swift` | **Modify** — add notification preference bindings |
| `Views/Settings/SettingsView.swift` | **Modify** — expand notifications section |
| `ViewModels/DashboardViewModel.swift` | **Modify** — schedule rescan reminder in load() |
| `App/AscendAIApp.swift` | **Modify** — call rescheduleIfNeeded() on init |

---

## Notification Identifiers

| Identifier | Type | Repeats |
|-----------|------|---------|
| `ascend.morning` | Daily task reminder | Yes (daily) |
| `ascend.evening` | Streak nudge | Yes (daily) |
| `ascend.rescan` | Re-analysis ready | No (once) |

---

## App Store Considerations

- `NSUserNotificationsUsageDescription` key must be added to `Info.plist` with copy: `"Ascend AI uses notifications to remind you to complete your daily routine and alert you when your re-analysis is ready."`
- Permission is requested after meaningful engagement (post score reveal) — best practice, avoids early denial
- No remote push notifications — local only, no APNs entitlement required
