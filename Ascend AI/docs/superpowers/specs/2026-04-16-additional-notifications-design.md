# Ascend AI — Additional Notifications Design

**Date:** 2026-04-16  
**Status:** Approved

---

## Overview

Add 4 new local notification types to `NotificationService`. All new logic centralizes in the existing singleton. Two notifications hook into `DashboardViewModel`, one hooks into the app launch flow, and one is a repeating weekly trigger.

---

## New Notification Types

### 1. Streak Milestone (`ascend.milestone.7/14/30`)

**When:** Fires immediately (1-second trigger) when `DashboardViewModel.load()` detects the streak value is exactly 7, 14, or 30.

**De-duplication:** A UserDefaults boolean key per threshold (`ascend.milestone.7`, `ascend.milestone.14`, `ascend.milestone.30`) prevents re-firing. These keys are **not** cleared on `cancelAll()` — milestones are permanent achievements.

**Copy:**

| Streak | Title | Body |
|--------|-------|------|
| 7 | `🔥 7-day streak.` | `A full week of consistency. Keep going.` |
| 14 | `🔥 2 weeks straight.` | `Two weeks in. You're building something real.` |
| 30 | `🔥 30 days. Rare.` | `A month of daily work. Most people quit by now.` |

**Identifier pattern:** `ascend.milestone.7`, `ascend.milestone.14`, `ascend.milestone.30`

---

### 2. Task Completion (`ascend.alldone`)

**When:** Fires immediately (1-second trigger) inside `DashboardViewModel.toggleTask()` after a successful Supabase update, when `tasks.allSatisfy({ $0.completed })` is true.

**De-duplication:** `ascend.allDoneDate` UserDefaults key stores the last date the notification fired (UTC day). Skips firing if already fired today. This key **is** cleared in `cancelAll()` so it resets on sign-out.

**Copy:**

| Field | Content |
|-------|---------|
| Title | `✅ All done for today.` |
| Body | `Streak locked in. See you tomorrow.` |

---

### 3. Comeback Nudge (`ascend.comeback`)

**When:** Scheduled on every app launch (when `onboardingComplete` is true). Uses `UNTimeIntervalNotificationTrigger` with `3 * 24 * 60 * 60` seconds (3 days). Each launch cancels the previous request and reschedules — so it only fires if the user genuinely doesn't open the app for 3 days straight.

**Copy:**

| Field | Content |
|-------|---------|
| Title | `Don't slip.` |
| Body | `You haven't opened Ascend in 3 days. Your routine is waiting.` |

No emoji — the bluntness is intentional.

---

### 4. Weekly Summary (`ascend.weekly`)

**When:** Every Sunday at 10:00 AM. Repeating `UNCalendarNotificationTrigger` with `weekday = 1, hour = 10, minute = 0`.

**Copy:**

| Field | Content |
|-------|---------|
| Title | `📊 Weekly recap.` |
| Body | `Check in on your progress and see how your streak is holding up.` |

Added to `rescheduleIfNeeded()` so it auto-repairs on launch if cleared by the OS.

---

## Files Changed

| File | Action |
|------|--------|
| `Services/NotificationService.swift` | **Modify** — add 4 new methods + `cancelAll()` update |
| `ViewModels/DashboardViewModel.swift` | **Modify** — call streak milestone + all-done checks |
| `App/AscendAIApp.swift` | **Modify** — call `scheduleCombackNudge()` on launch |

---

## NotificationService Additions

### New methods

```
scheduleStreakMilestone(streak: Int)
scheduleAllTasksDoneIfNeeded()
scheduleCombackNudge()
scheduleWeeklySummary()
```

### `rescheduleIfNeeded()` update

Add `ascend.weekly` to the repair check:
```swift
if !ids.contains("ascend.weekly") { scheduleWeeklySummary() }
```

### `cancelAll()` update

Add `ascend.allDoneDate` key removal (milestone keys intentionally preserved):
```swift
UserDefaults.standard.removeObject(forKey: "ascend.allDoneDate")
```

---

## DashboardViewModel Changes

**In `load()`**, after `streak = fetchedUser.streak`:
```swift
NotificationService.shared.scheduleStreakMilestone(streak: streak)
```

**In `toggleTask()`**, after successful Supabase update when `newValue == true`:
```swift
if tasks.allSatisfy({ $0.completed }) {
    await NotificationService.shared.scheduleAllTasksDoneIfNeeded()
}
```

Note: `scheduleAllTasksDoneIfNeeded()` must be `async` to check authorization status before scheduling.

---

## AscendAIApp Change

In the `.task` closure, alongside `rescheduleIfNeeded()`:
```swift
if onboardingComplete {
    await NotificationService.shared.rescheduleIfNeeded()
    NotificationService.shared.scheduleCombackNudge()
}
```

---

## Notification Identifier Registry (Complete)

| Identifier | Type | Repeats | Fires |
|---|---|---|---|
| `ascend.morning` | Daily reminder | Yes | User-set time (default 8 AM) |
| `ascend.evening` | Streak nudge | Yes | User-set time (default 8 PM) |
| `ascend.rescan` | Re-analysis ready | No | 7 days after last analysis |
| `ascend.milestone.7` | Streak milestone | No | When streak = 7 |
| `ascend.milestone.14` | Streak milestone | No | When streak = 14 |
| `ascend.milestone.30` | Streak milestone | No | When streak = 30 |
| `ascend.alldone` | All tasks done | No | When all tasks complete |
| `ascend.comeback` | Inactivity nudge | No | 3 days after last launch |
| `ascend.weekly` | Weekly recap | Yes | Every Sunday 10 AM |
