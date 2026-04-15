# Additional Notifications Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add 4 new local notifications — streak milestones (7/14/30 days), all-tasks-done confirmation, 3-day inactivity comeback nudge, and a weekly Sunday recap.

**Architecture:** All new scheduling logic lives in `NotificationService` as new methods. `DashboardViewModel` calls into the service after streak loads and after task toggles. `AscendAIApp` schedules the comeback nudge on every launch. No new files are created.

**Tech Stack:** Swift/SwiftUI iOS 17+, `UserNotifications`, `UNTimeIntervalNotificationTrigger`, `UNCalendarNotificationTrigger`, `UserDefaults`

---

## File Map

| File | Action |
|------|--------|
| `Ascend AI/Ascend AI/Services/NotificationService.swift` | **Modify** — add 4 methods, update `rescheduleIfNeeded`, update `cancelAll` |
| `Ascend AI/Ascend AI/ViewModels/DashboardViewModel.swift` | **Modify** — call streak milestone in `load()`, call all-done in `toggleTask()` |
| `Ascend AI/Ascend AI/App/AscendAIApp.swift` | **Modify** — call `scheduleCombackNudge()` on each launch |

---

## Task 1: NotificationService — 4 New Methods

**Files:**
- Modify: `Ascend AI/Ascend AI/Services/NotificationService.swift`

- [ ] **Step 1: Add streak milestone method**

Insert after the `scheduleRescanReminder` method and before `rescheduleIfNeeded`. Add a new `// MARK: - Engagement` section with:

```swift
// MARK: - Engagement

func scheduleStreakMilestone(streak: Int) {
    let milestones = [7, 14, 30]
    guard milestones.contains(streak) else { return }
    let key = "ascend.milestone.\(streak)"
    guard !UserDefaults.standard.bool(forKey: key) else { return }
    let content = UNMutableNotificationContent()
    switch streak {
    case 7:
        content.title = "🔥 7-day streak."
        content.body = "A full week of consistency. Keep going."
    case 14:
        content.title = "🔥 2 weeks straight."
        content.body = "Two weeks in. You're building something real."
    default:
        content.title = "🔥 30 days. Rare."
        content.body = "A month of daily work. Most people quit by now."
    }
    content.sound = .default
    let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
    center.add(UNNotificationRequest(identifier: key, content: content, trigger: trigger))
    UserDefaults.standard.set(true, forKey: key)
}

func scheduleAllTasksDoneIfNeeded() async {
    let settings = await center.notificationSettings()
    guard settings.authorizationStatus == .authorized else { return }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    let key = "ascend.allDoneDate"
    if let lastFired = UserDefaults.standard.object(forKey: key) as? Date,
       calendar.isDate(lastFired, inSameDayAs: Date()) { return }
    let content = UNMutableNotificationContent()
    content.title = "✅ All done for today."
    content.body = "Streak locked in. See you tomorrow."
    content.sound = .default
    let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
    center.add(UNNotificationRequest(identifier: "ascend.alldone", content: content, trigger: trigger))
    UserDefaults.standard.set(Date(), forKey: key)
}

func scheduleCombackNudge() {
    center.removePendingNotificationRequests(withIdentifiers: ["ascend.comeback"])
    let content = UNMutableNotificationContent()
    content.title = "Don't slip."
    content.body = "You haven't opened Ascend in 3 days. Your routine is waiting."
    content.sound = .default
    let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3 * 24 * 60 * 60, repeats: false)
    center.add(UNNotificationRequest(identifier: "ascend.comeback", content: content, trigger: trigger))
}

func scheduleWeeklySummary() {
    center.removePendingNotificationRequests(withIdentifiers: ["ascend.weekly"])
    let content = UNMutableNotificationContent()
    content.title = "📊 Weekly recap."
    content.body = "Check in on your progress and see how your streak is holding up."
    content.sound = .default
    var components = DateComponents()
    components.weekday = 1
    components.hour = 10
    components.minute = 0
    let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
    center.add(UNNotificationRequest(identifier: "ascend.weekly", content: content, trigger: trigger))
}
```

- [ ] **Step 2: Update `rescheduleIfNeeded()` to repair weekly summary**

Find the current `rescheduleIfNeeded()`:
```swift
func rescheduleIfNeeded() async {
    let settings = await center.notificationSettings()
    guard settings.authorizationStatus == .authorized else { return }
    let pending = await center.pendingNotificationRequests()
    let ids = Set(pending.map { $0.identifier })
    if morningEnabled && !ids.contains("ascend.morning") { scheduleDailyReminder() }
    if eveningEnabled && !ids.contains("ascend.evening") { scheduleEveningNudge() }
}
```

Replace with:
```swift
func rescheduleIfNeeded() async {
    let settings = await center.notificationSettings()
    guard settings.authorizationStatus == .authorized else { return }
    let pending = await center.pendingNotificationRequests()
    let ids = Set(pending.map { $0.identifier })
    if morningEnabled && !ids.contains("ascend.morning") { scheduleDailyReminder() }
    if eveningEnabled && !ids.contains("ascend.evening") { scheduleEveningNudge() }
    if !ids.contains("ascend.weekly") { scheduleWeeklySummary() }
}
```

- [ ] **Step 3: Update `cancelAll()` to clear `ascend.allDoneDate`**

Find the current `cancelAll()`:
```swift
func cancelAll() {
    center.removeAllPendingNotificationRequests()
    center.removeAllDeliveredNotifications()
    UserDefaults.standard.removeObject(forKey: "ascend.morningEnabled")
    UserDefaults.standard.removeObject(forKey: "ascend.eveningEnabled")
    UserDefaults.standard.removeObject(forKey: "ascend.morningHour")
    UserDefaults.standard.removeObject(forKey: "ascend.morningMinute")
    UserDefaults.standard.removeObject(forKey: "ascend.eveningHour")
    UserDefaults.standard.removeObject(forKey: "ascend.eveningMinute")
}
```

Replace with:
```swift
func cancelAll() {
    center.removeAllPendingNotificationRequests()
    center.removeAllDeliveredNotifications()
    UserDefaults.standard.removeObject(forKey: "ascend.morningEnabled")
    UserDefaults.standard.removeObject(forKey: "ascend.eveningEnabled")
    UserDefaults.standard.removeObject(forKey: "ascend.morningHour")
    UserDefaults.standard.removeObject(forKey: "ascend.morningMinute")
    UserDefaults.standard.removeObject(forKey: "ascend.eveningHour")
    UserDefaults.standard.removeObject(forKey: "ascend.eveningMinute")
    UserDefaults.standard.removeObject(forKey: "ascend.allDoneDate")
}
```

Note: `ascend.milestone.7`, `ascend.milestone.14`, `ascend.milestone.30` are intentionally NOT cleared — milestones are permanent achievements.

- [ ] **Step 4: Build to verify**

```bash
xcodebuild -scheme "Ascend AI" -destination "platform=iOS Simulator,name=iPhone 17 Pro" build 2>&1 | tail -5
```

Expected: `** BUILD SUCCEEDED **`

- [ ] **Step 5: Commit**

```bash
git add "Ascend AI/Ascend AI/Services/NotificationService.swift"
git commit -m "feat: add streak milestone, all-done, comeback, and weekly notifications"
```

---

## Task 2: DashboardViewModel — Hook Streak Milestone and All-Done

**Files:**
- Modify: `Ascend AI/Ascend AI/ViewModels/DashboardViewModel.swift`

- [ ] **Step 1: Add streak milestone call in `load()`**

In `load()`, find this line:
```swift
streak = fetchedUser.streak
```

Add the call immediately after it:
```swift
streak = fetchedUser.streak
NotificationService.shared.scheduleStreakMilestone(streak: streak)
```

- [ ] **Step 2: Add all-done check in `toggleTask()`**

Find the current `toggleTask()`:
```swift
func toggleTask(_ task: AscendTask) async {
    guard let index = tasks.firstIndex(where: { $0.id == task.id }) else { return }
    let newValue = !tasks[index].completed
    tasks[index].completed = newValue
    do {
        try await SupabaseService.shared.updateTaskCompletion(taskId: task.id, completed: newValue)
    } catch {
        tasks[index].completed = !newValue
        self.error = "Couldn't update task. Try again."
    }
}
```

Replace with:
```swift
func toggleTask(_ task: AscendTask) async {
    guard let index = tasks.firstIndex(where: { $0.id == task.id }) else { return }
    let newValue = !tasks[index].completed
    tasks[index].completed = newValue
    do {
        try await SupabaseService.shared.updateTaskCompletion(taskId: task.id, completed: newValue)
        if newValue && tasks.allSatisfy({ $0.completed }) {
            await NotificationService.shared.scheduleAllTasksDoneIfNeeded()
        }
    } catch {
        tasks[index].completed = !newValue
        self.error = "Couldn't update task. Try again."
    }
}
```

The `if newValue` guard ensures we only check when marking a task complete (not when un-checking), and `tasks.allSatisfy({ $0.completed })` confirms every task is done before firing.

- [ ] **Step 3: Build to verify**

```bash
xcodebuild -scheme "Ascend AI" -destination "platform=iOS Simulator,name=iPhone 17 Pro" build 2>&1 | tail -5
```

Expected: `** BUILD SUCCEEDED **`

- [ ] **Step 4: Commit**

```bash
git add "Ascend AI/Ascend AI/ViewModels/DashboardViewModel.swift"
git commit -m "feat: hook streak milestone and all-done notifications into DashboardViewModel"
```

---

## Task 3: AscendAIApp — Schedule Comeback Nudge on Launch

**Files:**
- Modify: `Ascend AI/Ascend AI/App/AscendAIApp.swift`

- [ ] **Step 1: Add comeback nudge to the launch task**

Find the current `.task` closure:
```swift
.task {
    await purchaseService.refreshStatus()
    if onboardingComplete {
        await NotificationService.shared.rescheduleIfNeeded()
    }
}
```

Replace with:
```swift
.task {
    await purchaseService.refreshStatus()
    if onboardingComplete {
        await NotificationService.shared.rescheduleIfNeeded()
        NotificationService.shared.scheduleCombackNudge()
    }
}
```

`scheduleCombackNudge()` cancels any existing `ascend.comeback` request and schedules a fresh one 3 days out on every launch. This means the nudge only fires if the user genuinely doesn't open the app for 3 days.

- [ ] **Step 2: Build to verify**

```bash
xcodebuild -scheme "Ascend AI" -destination "platform=iOS Simulator,name=iPhone 17 Pro" build 2>&1 | tail -5
```

Expected: `** BUILD SUCCEEDED **`

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI/App/AscendAIApp.swift"
git commit -m "feat: schedule comeback nudge on every app launch"
```

---

## Task 4: Update Notifications Reference Doc

**Files:**
- Modify: `docs/notifications-reference.md`

- [ ] **Step 1: Replace the file contents**

```markdown
# Notification Messages Reference

## 1. Morning Reminder
**When:** Daily at 8:00 AM (user-configurable)

| Field | Content |
|-------|---------|
| **Title** | Rise and grind. |
| **Body** | Complete today's routine — don't break your streak. |

---

## 2. Evening Nudge
**When:** Daily at 8:00 PM (user-configurable)

| Field | Content |
|-------|---------|
| **Title** | Don't break your streak. |
| **Body** | Finish today's tasks before midnight. |

---

## 3. Re-Analysis Ready
**When:** Once, exactly 7 days after the user's last analysis

| Field | Content |
|-------|---------|
| **Title** | Your re-analysis is ready. |
| **Body** | 7 days have passed. Let's see your progress. |

---

## 4. Streak Milestone — 7 Days
**When:** Once, when streak reaches 7 (permanent, never re-fires)

| Field | Content |
|-------|---------|
| **Title** | 🔥 7-day streak. |
| **Body** | A full week of consistency. Keep going. |

---

## 5. Streak Milestone — 14 Days
**When:** Once, when streak reaches 14 (permanent, never re-fires)

| Field | Content |
|-------|---------|
| **Title** | 🔥 2 weeks straight. |
| **Body** | Two weeks in. You're building something real. |

---

## 6. Streak Milestone — 30 Days
**When:** Once, when streak reaches 30 (permanent, never re-fires)

| Field | Content |
|-------|---------|
| **Title** | 🔥 30 days. Rare. |
| **Body** | A month of daily work. Most people quit by now. |

---

## 7. All Tasks Done
**When:** Once per day, when the user completes their last task

| Field | Content |
|-------|---------|
| **Title** | ✅ All done for today. |
| **Body** | Streak locked in. See you tomorrow. |

---

## 8. Comeback Nudge
**When:** 3 days after the last app launch (resets on every open)

| Field | Content |
|-------|---------|
| **Title** | Don't slip. |
| **Body** | You haven't opened Ascend in 3 days. Your routine is waiting. |

---

## 9. Weekly Recap
**When:** Every Sunday at 10:00 AM

| Field | Content |
|-------|---------|
| **Title** | 📊 Weekly recap. |
| **Body** | Check in on your progress and see how your streak is holding up. |

---

## Permission Request (iOS System Dialog)

**When:** Onboarding step 13, after score reveal

**In-app screen copy:**
- Headline: `Never miss a day.`
- Body: `Get reminders to complete your routine and alerts when your re-analysis is ready.`
- Primary button: `Enable Notifications`
- Skip link: `Maybe Later`

**iOS permission dialog usage description:**
> Ascend AI uses notifications to remind you to complete your daily routine and alert you when your re-analysis is ready.
```

- [ ] **Step 2: Commit**

```bash
git add "docs/notifications-reference.md"
git commit -m "docs: update notifications reference with all 9 notification types"
```
