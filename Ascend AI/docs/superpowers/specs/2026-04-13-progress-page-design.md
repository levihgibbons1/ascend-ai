# Progress Page — Design Spec
**Date:** 2026-04-13  
**Status:** Approved  

---

## Overview

The Progress page is the second tab in the app's bottom nav (`chart.line.uptrend.xyaxis`). It is a deep-dive training log — distinct in feel from the Dashboard's at-a-glance widget layout. Users come here to review their history, check off their routine with full context, and see how far they've come.

---

## Sections (top to bottom)

### 1. Header
- Title: `"Progress."` — heavy weight, matching Dashboard header style
- Date in top-right corner (e.g. `APR 13`), matching Dashboard
- Same `Theme.Colors.background` base, `Theme.Typography.headingLarge()` font

---

### 2. This Week — Weekly Day Strip
A 7-day row showing M through S for the current week.

**Day cell states:**
| State | Circle fill | Label color |
|---|---|---|
| Full (3/3) | `Theme.Colors.accent` solid | Gold |
| Partial (1–2/3) | `Theme.Colors.accent` at 30% opacity, number inside | Muted |
| Missed (0/3) | Dark `#1d1900`, no content | Dim |
| Today (in progress) | `#2a2200` with gold border | Gold |

**Behaviour:**
- Left/right chevrons navigate to previous/next weeks
- Tapping any day opens a bottom sheet (`sheet`) showing that day's tasks and their completed/incomplete state
- Below the card: subtle italic hint — `"Tap any day to review that day's tasks"`

---

### 3. Score
Two elements side by side in an `HStack(spacing: 10)`:

**Score chart card (flex: expands to fill):**
- Same gradient background as `ScoreCardView` — `linear-gradient(#1d1900 → #120f00)`, gold border at `0.16` opacity
- Label: `"30-DAY TREND"` in small caps
- Large current score number in `Theme.Colors.accent`
- Delta line: `"+3 this month"` in green/red depending on direction
- Mini line chart below — gold stroke `1.8pt`, gradient fill underneath, dot at the latest point

**Stat pills column (fixed width ~106pt):**
- Two pills stacked vertically: `BEST` and `AVG`
- Each: `Theme.Colors.surface` background, large white number, small grey sub-label (e.g. `"Apr 2"`, `"this month"`)

---

### 4. Routine
**Section header row** contains both the `"ROUTINE"` section label and the morning/night pill switcher in the same horizontal row — switcher floats to the right.

**Pill switcher:**
- Background: `#161616`, border: `rgba(255,255,255,0.07)`, corner radius 8
- Two segments: `Morning` (sunrise SF Symbol) and `Night` (moon SF Symbol), each with icon + label
- Active segment: `#2a2200` background, `Theme.Colors.accent` text/icon
- **Default selection is time-aware:** before 5pm → Morning; 5pm or later → Night
- Switching is instant, no animation required for MVP

**Task list card:**
- `Theme.Colors.surface` background, `16px` corner radius, `rgba(255,255,255,0.06)` border
- Each task row:
  - Gold-filled checkbox (done) or empty bordered checkbox (undone)
  - Task name — struck through and dimmed when done
  - Sub-label: `"CATEGORY · SUBCATEGORY"` in small caps (e.g. `SKINCARE · MORNING`, `JAWLINE · DEFINITION`)
  - Trailing `ⓘ` button (circle with `i`) — taps open a sheet with the tip for that task (what it is, when to do it, why it helps)
- Completion bar at card bottom: gold gradient fill, `"X of 3 tasks complete today"` label

---

### 5. Achievements

**Earned (prominent):**
- Section label row: `"EARNED"` on left, `"N unlocked"` count in gold on right
- Uniform 3-column grid — every badge the same size
- Each badge tile: `#1e1e1e` background, `14px` corner radius, no border
  - Gold icon in a `#2a2200` rounded square (`40×40pt`, `12px` radius)
  - Badge name in `Theme.Colors.accent` below
- Tapping a badge opens a detail sheet: badge name, description of what it means, the date it was earned, and how it was achieved

**Locked (very muted):**
- Section label `"LOCKED"` rendered at `#2e2e2e` — barely visible
- Flat list, no card backgrounds
- Each row: very small dim icon (35% opacity), grey name, faint lock icon on trailing edge
- No border, no background — just text rows separated by a `rgba(255,255,255,0.03)` divider

---

### 6. Activity History — Heatmap
- Section label: `"ACTIVITY HISTORY"`
- `Theme.Colors.surface` card, `16px` corner radius
- Label: `"ALL TIME · TASK COMPLETION"` in small caps above the grid
- Month labels row above the grid (Jan, Feb, Mar, Apr…)
- Day-of-week labels (M, T, W, T, F, S, S) on the left
- **Grid:** CSS/SwiftUI grid, 7 rows × N columns (one column per week), `grid-auto-flow: column`
- Cell intensity levels:
  - None: `#1e1e1e`
  - 1/3 tasks: `Theme.Colors.accent` at 22% opacity
  - 2/3 tasks: `Theme.Colors.accent` at 50% opacity
  - 3/3 tasks: `Theme.Colors.accent` solid
- Legend: `Less ■ ■ ■ ■ More` right-aligned below grid

---

## Navigation & Tab Bar
- Tab bar matches existing `ContentView.swift`:
  - Dashboard: `house` SF Symbol
  - Progress: `chart.line.uptrend.xyaxis` SF Symbol (active, gold)
  - Settings: `gearshape` SF Symbol
- Tab bar background: `#0A0A0A`, top border `#1e1e1e`

---

## Day Detail Sheet (tapped from weekly strip)
- Presented as `.sheet` with `.presentationDetents([.medium])`
- Shows the date as a title (e.g. `"Monday, Apr 7"`)
- Lists all tasks for that day with their completed/incomplete state
- Read-only — no toggling past-day tasks

## Task Tip Sheet (tapped from ⓘ button)
- Presented as `.sheet` with `.presentationDetents([.medium])`
- Shows: task name, category, why it helps, when to do it, and any technique notes
- Content sourced from the routine data associated with each task

---

## ViewModel — `ProgressViewModel`
Needs to be extended with:
```swift
var weekTaskHistory: [Date: [AscendTask]] = [:]  // keyed by day
var scoreHistory: [Analysis] = []
var selectedRoutineSlot: RoutineSlot = .morning   // .morning | .night, auto-set on appear
var achievements: [Achievement] = []

enum RoutineSlot { case morning, night }
```

`selectedRoutineSlot` defaults based on `Calendar.current.component(.hour, from: Date()) < 17`.

---

## Design Rules (carry-forward from CLAUDE.md)
- No inline styles — all from `Theme.swift`
- No emojis — SF Symbols only
- No hardcoded colors — extend `Theme.Colors` if new values are needed
- Dark only, no light mode
- All async operations show loading state
- Views stay thin — logic in `ProgressViewModel`
