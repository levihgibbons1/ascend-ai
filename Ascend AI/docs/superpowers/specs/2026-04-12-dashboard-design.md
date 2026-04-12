# Dashboard Design Spec
**Date:** 2026-04-12  
**Status:** Approved  
**Scope:** Main app screen post-onboarding — `DashboardView` + `DashboardViewModel`

---

## Overview

The dashboard is the primary screen users land on after completing onboarding. It surfaces their current appearance score, streak, today's AI-generated routine tasks, a 30-day progress sparkline, and a next-analysis countdown. It is one tab of a three-tab app (Home, Progress, Settings).

---

## Layout

Vertically scrolling card feed (`ScrollView`) with a persistent bottom tab bar. Cards are ordered top-to-bottom:

1. Score card
2. Streak card
3. Daily Tasks card
4. Bottom row (sparkline + next analysis, side by side in a 2-column grid)

All cards use `Theme.Colors` and `Theme` spacing/radius constants — no inline styles.

---

## Components

### Score Card
- Gold gradient background (`#1d1900` → `#120f00`), `Theme.Radius.card` (16px)
- Score number: 68pt, `Theme.Typography.displayLarge`, `Theme.Colors.accent` (#F0B429)
- Delta label below number: e.g. "+3 this week", green (`Theme.Colors.success`) for positive, red for negative, grey for zero
- Progress bar: 3px track, fill width = `score / 100`, gradient from muted gold to `#F0B429`
- Range labels: "0", "Avg {avgScore}", "100" in `Theme.Colors.textTertiary`
- `avgScore` is hardcoded to 61 for MVP; replace with real cohort data later

### Streak Card
- Dark card (`Theme.Colors.surface`), `Theme.Radius.card`
- Left: streak count in 40pt bold, "days" label, "Consistent" subtitle in `textTertiary`
- Right: 7-dot row representing the last 7 days
  - Filled gold dot = completed day
  - Gold-outlined dark dot = today (in progress)
  - Dark unfilled dot = missed day
- Dot data derived from `tasks` table: a day is "complete" if all tasks for that date are marked done

### Daily Tasks Card
- Header row: "Daily Tasks" title + dynamic completion pill ("X / N") in gold
- Task rows: dynamic — renders however many tasks `routine.tasks` contains (no hardcoded count)
- Each row: 22px checkbox (7px radius), task name, category label in `textTertiary`
- Completed task: checkbox filled gold with checkmark, name gets strikethrough + `textTertiary` color
- Dividers between rows (1px, `Theme.Colors.separator`); no divider after last row
- Empty state (no routine yet): single row reading "Your routine is being prepared" in `textSecondary`

### Sparkline Card (bottom-left)
- "30-day trend" label
- SVG-style line chart using SwiftUI `Path`: plots last 30 `Analysis.score` values
- Line stroke: `Theme.Colors.accent`, 1.8px, rounded linecap
- Gradient fill beneath line: accent → transparent
- Live endpoint dot: 3px filled circle at latest data point
- "Trending up" / "Trending down" / "Holding steady" label below, coloured green/red/grey
- Minimum 2 data points required to draw line; single point shows a dot only; no data shows "—"

### Next Analysis Card (bottom-right)
- Gold-tinted background, gold border
- "Next analysis" section label, "Rescan face" title, "Track your changes" subtitle
- Gold badge: days remaining (e.g. "5 DAYS") — calculated as `7 - daysSinceLastAnalysis`
- Tappable only when `daysSinceLastAnalysis >= 7`; when locked, badge reads "X DAYS" and tap does nothing
- When unlocked: navigates to the selfie upload / analysis flow

---

## Tab Bar

Persistent `TabView` wrapping Dashboard, Progress, and Settings screens.

| Tab | Label | Icon | Active colour |
|-----|-------|------|---------------|
| 0 | Home | House outline (SF Symbols: `house`) | `Theme.Colors.accent` |
| 1 | Progress | Trend arrow (SF Symbols: `chart.line.uptrend.xyaxis`) | `Theme.Colors.accent` |
| 2 | Settings | Gear cog (SF Symbols: `gearshape`) | `Theme.Colors.accent` |

Active tab shows gold icon + label + 4px gold dot below label. Inactive tabs show `textTertiary` icon + label, no dot.

---

## Data Flow

`DashboardViewModel` (`@Observable`) is instantiated once in `ContentView` and passed via `.environment()`.

**On appear (initial load):**
1. Set `isLoading = true`
2. Fetch in parallel via `SupabaseService`:
   - Last 30 `Analysis` records for current user → `scoreHistory` (sorted descending by date)
     - `currentScore` = `scoreHistory[0].score`
     - `scoreDelta` = `scoreHistory[0].score - scoreHistory[1].score` (nil if fewer than 2 records)
   - Current `Routine` → today's `[AscendTask]`
   - `AscendUser` → `streak`
3. Set `isLoading = false`; populate state

**Task toggle:**
1. Optimistic local update: flip `task.completed`
2. Write to `tasks` table via `SupabaseService`
3. On failure: revert local state, set `error` message

**Pull to refresh:**
- `refreshable` modifier on `ScrollView` re-runs the full fetch sequence

**Error handling:**
- Network errors surface as a non-blocking inline banner beneath the header
- Never show raw API errors; use generic "Couldn't load your data. Pull to refresh."
- Loading state uses shimmer placeholders (via `Theme`'s `ShimmerOverlay`) on each card

---

## Interactions & Animations

- **Score count-up**: on first appearance after onboarding only, score animates from 0 → actual value over ~0.6s with a spring. Gated by `@AppStorage("hasSeenDashboard")` — set to `true` after the animation completes. Subsequent opens show the value immediately.
- **Task checkbox tap**: `UIImpactFeedbackGenerator(.medium)` haptic + animated checkmark draw + strikethrough
- **All tasks complete**: brief gold flash on the tasks card header (background pulse), no modal
- **Tab switching**: default SwiftUI `TabView` transition
- **Pull to refresh**: standard

> Animations are intentionally minimal for MVP. Exact curves and durations to be tuned during implementation.

---

## Files Affected

| File | Change |
|------|--------|
| `Views/Dashboard/DashboardView.swift` | Full rewrite — replace placeholder |
| `ViewModels/DashboardViewModel.swift` | Implement fetch logic, task toggle, error/loading state |
| `Views/Dashboard/ScoreCardView.swift` | New — extracted card component |
| `Views/Dashboard/StreakCardView.swift` | New — extracted card component |
| `Views/Dashboard/TasksCardView.swift` | New — extracted card component |
| `Views/Dashboard/SparklineView.swift` | New — SwiftUI Path sparkline |
| `Views/Dashboard/NextAnalysisCardView.swift` | New — extracted card component |
| `Views/ContentView.swift` | Wrap in `TabView` with Progress + Settings tabs (stub views if not built) |

---

## Out of Scope (this spec)

- Progress screen implementation
- Settings screen implementation
- Score delta calculation logic (server-side)
- Streak increment logic (server-side)
- Cohort average score (hardcoded 61 for MVP)
