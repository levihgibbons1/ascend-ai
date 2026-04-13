# Progress Page Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a full Progress page with weekly day strip, score chart, morning/night routine switcher, achievements grid, and activity heatmap.

**Architecture:** MVVM — all data logic lives in `ProgressViewModel`, views are pure rendering. Seven focused subviews compose into `ProgressScreenView`. Achievements are computed client-side from existing data (no new table). The morning/night split uses a new `slot` field on `AscendTask` (Supabase migration + model update included).

**Tech Stack:** SwiftUI, Swift Concurrency (async/await), Supabase via `SupabaseService`, SF Symbols, `Theme.swift` design tokens.

---

## File Map

| Action | File | Responsibility |
|---|---|---|
| Modify | `Models/Task.swift` | Add `slot: String` to `AscendTask` |
| Modify | `Services/SupabaseService.swift` | Add `fetchAllTimeTasks` |
| Modify | `ViewModels/ProgressViewModel.swift` | Full implementation |
| Replace | `Views/Progress/ProgressScreenView.swift` | Root scroll view, section labels, composes all subviews |
| Create | `Views/Progress/WeeklyStripView.swift` | 7-day strip + week navigation |
| Create | `Views/Progress/ProgressScoreCardView.swift` | 30-day line chart + Best/Avg stat pills |
| Create | `Views/Progress/RoutineCardView.swift` | Morning/night pill switcher + task list card |
| Create | `Views/Progress/ProgressTaskRowView.swift` | Single task row with ⓘ button |
| Create | `Views/Progress/DayDetailSheet.swift` | Sheet shown when tapping a day in weekly strip |
| Create | `Views/Progress/TaskTipSheet.swift` | Sheet shown when tapping ⓘ on a task |
| Create | `Views/Progress/AchievementsView.swift` | Earned 3-col grid + muted locked list |
| Create | `Views/Progress/HeatmapView.swift` | GitHub-style contribution grid |
| Create | `Ascend AITests/ProgressViewModelTests.swift` | Unit tests for ViewModel logic |

---

## Task 1: Add `slot` to `AscendTask` + Supabase migration

**Files:**
- Modify: `Ascend AI/Ascend AI/Models/Task.swift`

- [ ] **Step 1: Add `slot` column to Supabase**

In Supabase dashboard → SQL Editor, run:
```sql
ALTER TABLE tasks ADD COLUMN IF NOT EXISTS slot text NOT NULL DEFAULT 'morning';
```

- [ ] **Step 2: Update `AscendTask` model**

Replace the full content of `Ascend AI/Ascend AI/Models/Task.swift`:

```swift
import Foundation

struct AscendTask: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let category: String
    let title: String
    var completed: Bool
    let date: Date
    var slot: String

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case category
        case title
        case completed
        case date
        case slot
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        userId = try container.decode(UUID.self, forKey: .userId)
        category = try container.decode(String.self, forKey: .category)
        title = try container.decode(String.self, forKey: .title)
        completed = try container.decode(Bool.self, forKey: .completed)
        date = try container.decode(Date.self, forKey: .date)
        slot = (try? container.decode(String.self, forKey: .slot)) ?? "morning"
    }

    init(id: UUID, userId: UUID, category: String, title: String, completed: Bool, date: Date, slot: String = "morning") {
        self.id = id
        self.userId = userId
        self.category = category
        self.title = title
        self.completed = completed
        self.date = date
        self.slot = slot
    }
}

struct Routine: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let generatedAt: Date
    let planJson: [AscendTask]

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case generatedAt = "generated_at"
        case planJson = "plan_json"
    }
}
```

- [ ] **Step 3: Build (Cmd+B) — confirm no errors**

- [ ] **Step 4: Commit**
```bash
git add "Ascend AI/Ascend AI/Ascend AI/Models/Task.swift"
git commit -m "feat: add slot field to AscendTask for morning/night routine split"
```

---

## Task 2: Add `fetchAllTimeTasks` to `SupabaseService`

**Files:**
- Modify: `Ascend AI/Ascend AI/Services/SupabaseService.swift`

- [ ] **Step 1: Add method after `fetchTasksInRange`**

In `SupabaseService.swift`, add this method after the existing `fetchTasksInRange` method:

```swift
func fetchAllTimeTasks(userId: UUID) async throws -> [AscendTask] {
    try await client
        .from("tasks")
        .select()
        .eq("user_id", value: userId.uuidString)
        .order("date", ascending: true)
        .execute()
        .value
}
```

- [ ] **Step 2: Build (Cmd+B) — confirm no errors**

- [ ] **Step 3: Commit**
```bash
git add "Ascend AI/Ascend AI/Ascend AI/Services/SupabaseService.swift"
git commit -m "feat: add fetchAllTimeTasks to SupabaseService"
```

---

## Task 3: `ProgressViewModel` — full implementation

**Files:**
- Modify: `Ascend AI/Ascend AI/ViewModels/ProgressViewModel.swift`
- Create: `Ascend AI/Ascend AITests/ProgressViewModelTests.swift`

- [ ] **Step 1: Write failing tests first**

Create `Ascend AI/Ascend AITests/ProgressViewModelTests.swift`:

```swift
import Testing
@testable import Ascend_AI
import Foundation

@Suite("ProgressViewModel")
struct ProgressViewModelTests {

    // MARK: - routineSlot default

    @Test("defaults to morning before 5pm")
    func defaultSlotMorning() {
        let vm = ProgressViewModel()
        // Simulate 10am
        let components = DateComponents(hour: 10, minute: 0)
        let date = Calendar.current.date(from: components)!
        XCTAssertEqual(vm.defaultSlot(for: date), .morning)
    }

    @Test("defaults to night at 5pm or later")
    func defaultSlotNight() {
        let vm = ProgressViewModel()
        let components = DateComponents(hour: 17, minute: 0)
        let date = Calendar.current.date(from: components)!
        XCTAssertEqual(vm.defaultSlot(for: date), .night)
    }

    // MARK: - filteredTasks

    @Test("filteredTasks returns only tasks matching selected slot")
    func filteredTasksSlot() {
        let vm = ProgressViewModel()
        vm.todayTasks = [
            AscendTask(id: UUID(), userId: UUID(), category: "Skincare", title: "A", completed: false, date: Date(), slot: "morning"),
            AscendTask(id: UUID(), userId: UUID(), category: "Hair", title: "B", completed: false, date: Date(), slot: "night"),
        ]
        vm.selectedSlot = .morning
        XCTAssertEqual(vm.filteredTasks.count, 1)
        XCTAssertEqual(vm.filteredTasks.first?.title, "A")
    }

    // MARK: - weekDayStates

    @Test("weekDayStates marks full day when all tasks complete")
    func weekDayStateFull() {
        let vm = ProgressViewModel()
        let today = Calendar.current.startOfDay(for: Date())
        vm.weekTaskHistory = [
            AscendTask(id: UUID(), userId: UUID(), category: "Skincare", title: "A", completed: true, date: today, slot: "morning"),
            AscendTask(id: UUID(), userId: UUID(), category: "Hair", title: "B", completed: true, date: today, slot: "night"),
        ]
        let state = vm.weekDayStates.last // today
        XCTAssertEqual(state, .full)
    }

    // MARK: - earnedAchievements

    @Test("earns FirstScan when score history is non-empty")
    func earnFirstScan() {
        let vm = ProgressViewModel()
        vm.scoreHistory = [
            Analysis(id: UUID(), userId: UUID(), score: 70,
                     feedback: AnalysisFeedback(strengths: [], improvements: [], summary: ""),
                     imageUrl: "", createdAt: Date())
        ]
        XCTAssert(vm.earnedAchievements.contains(where: { $0.id == "first_scan" }))
    }

    @Test("earns Score70 when top score is 70 or above")
    func earnScore70() {
        let vm = ProgressViewModel()
        vm.scoreHistory = [
            Analysis(id: UUID(), userId: UUID(), score: 72,
                     feedback: AnalysisFeedback(strengths: [], improvements: [], summary: ""),
                     imageUrl: "", createdAt: Date())
        ]
        XCTAssert(vm.earnedAchievements.contains(where: { $0.id == "score_70" }))
    }

    @Test("does not earn Score70 when top score is below 70")
    func noScore70() {
        let vm = ProgressViewModel()
        vm.scoreHistory = [
            Analysis(id: UUID(), userId: UUID(), score: 65,
                     feedback: AnalysisFeedback(strengths: [], improvements: [], summary: ""),
                     imageUrl: "", createdAt: Date())
        ]
        XCTAssertFalse(vm.earnedAchievements.contains(where: { $0.id == "score_70" }))
    }
}
```

- [ ] **Step 2: Run tests — confirm they fail**

In Xcode: Cmd+U. Expected: compile errors because `ProgressViewModel` lacks `defaultSlot`, `filteredTasks`, `weekDayStates`, `earnedAchievements`, `selectedSlot`, `todayTasks`.

- [ ] **Step 3: Implement `ProgressViewModel`**

Replace the full content of `Ascend AI/Ascend AI/ViewModels/ProgressViewModel.swift`:

```swift
import Foundation

struct Achievement: Identifiable {
    let id: String
    let title: String
    let systemImage: String
    let requirement: String
    var earnedDate: Date?

    var isEarned: Bool { earnedDate != nil }
}

@Observable
final class ProgressViewModel {
    var todayTasks: [AscendTask] = []
    var weekTaskHistory: [AscendTask] = []
    var allTimeTasks: [AscendTask] = []
    var scoreHistory: [Analysis] = []
    var streak: Int = 0
    var selectedSlot: RoutineSlot = .morning
    var selectedDay: Date? = nil
    var isLoading: Bool = false
    var error: String? = nil

    enum RoutineSlot: Equatable {
        case morning, night
    }

    // MARK: - Derived: slot default

    func defaultSlot(for date: Date = Date()) -> RoutineSlot {
        let hour = Calendar.current.component(.hour, from: date)
        return hour < 17 ? .morning : .night
    }

    // MARK: - Derived: routine

    var filteredTasks: [AscendTask] {
        let slotString = selectedSlot == .morning ? "morning" : "night"
        return todayTasks.filter { $0.slot == slotString }
    }

    var filteredTasksCompletedCount: Int {
        filteredTasks.filter { $0.completed }.count
    }

    // MARK: - Derived: weekly strip

    enum DayState: Equatable {
        case full, partial, empty, today
    }

    struct WeekDay: Identifiable {
        let id: Int
        let date: Date
        let initial: String
        let state: DayState
        let completedCount: Int
        let totalCount: Int
    }

    var weekDays: [WeekDay] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let today = Date()
        let dayInitials = ["M", "T", "W", "T", "F", "S", "S"]
        return (0..<7).map { index in
            let daysBack = 6 - index
            let day = calendar.date(byAdding: .day, value: -daysBack, to: today) ?? today
            let dayTasks = weekTaskHistory.filter { calendar.isDate($0.date, inSameDayAs: day) }
            let completed = dayTasks.filter { $0.completed }.count
            let total = dayTasks.count
            let state: DayState
            if daysBack == 0 {
                state = .today
            } else if total == 0 {
                state = .empty
            } else if completed == total {
                state = .full
            } else {
                state = .partial
            }
            // day initial: use weekday
            let weekday = calendar.component(.weekday, from: day)
            // weekday: 1=Sun,2=Mon,...7=Sat — map to M-S display order
            let initials = ["S", "M", "T", "W", "T", "F", "S"]
            return WeekDay(id: index, date: day, initial: initials[weekday - 1],
                           state: state, completedCount: completed, totalCount: total)
        }
    }

    // Used by tests — returns the last element state
    var weekDayStates: [DayState] {
        weekDays.map { $0.state }
    }

    func tasks(for day: Date) -> [AscendTask] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return weekTaskHistory.filter { calendar.isDate($0.date, inSameDayAs: day) }
    }

    // MARK: - Derived: score

    var currentScore: Int { scoreHistory.first?.score ?? 0 }

    var scoreMonthDelta: Int? {
        guard scoreHistory.count >= 2 else { return nil }
        return scoreHistory[0].score - scoreHistory.last!.score
    }

    var bestScore: Int { scoreHistory.map { $0.score }.max() ?? 0 }

    var bestScoreDate: Date? {
        scoreHistory.max(by: { $0.score < $1.score })?.createdAt
    }

    var avgScore: Int {
        guard !scoreHistory.isEmpty else { return 0 }
        return scoreHistory.map { $0.score }.reduce(0, +) / scoreHistory.count
    }

    var scoreSeries: [Int] { scoreHistory.reversed().map { $0.score } }

    // MARK: - Derived: heatmap

    struct HeatmapDay: Identifiable {
        let id: String
        let date: Date
        let level: Int   // 0 = none, 1 = 1/3, 2 = 2/3, 3 = 3/3
    }

    var heatmapData: [HeatmapDay] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        guard let earliest = allTimeTasks.map({ $0.date }).min() else { return [] }
        let start = calendar.startOfDay(for: earliest)
        let end = calendar.startOfDay(for: Date())
        var days: [HeatmapDay] = []
        var cursor = start
        while cursor <= end {
            let dayTasks = allTimeTasks.filter { calendar.isDate($0.date, inSameDayAs: cursor) }
            let completed = dayTasks.filter { $0.completed }.count
            let total = dayTasks.count
            let level: Int
            if total == 0 { level = 0 }
            else if completed == total { level = 3 }
            else if completed >= 2 { level = 2 }
            else { level = 1 }
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withFullDate]
            days.append(HeatmapDay(id: formatter.string(from: cursor), date: cursor, level: level))
            cursor = calendar.date(byAdding: .day, value: 1, to: cursor) ?? cursor
        }
        return days
    }

    // MARK: - Derived: achievements

    static let allAchievements: [Achievement] = [
        Achievement(id: "first_scan",   title: "First Scan",    systemImage: "person.crop.rectangle", requirement: "Upload your first photo"),
        Achievement(id: "streak_7",     title: "7-Day Streak",  systemImage: "chart.line.uptrend.xyaxis", requirement: "Stay consistent for 7 days"),
        Achievement(id: "score_70",     title: "Score 70+",     systemImage: "star",                  requirement: "Reach a score of 70 or above"),
        Achievement(id: "perfect_week", title: "Perfect Week",  systemImage: "briefcase",             requirement: "Complete all tasks every day for a week"),
        Achievement(id: "top_tier",     title: "Top Tier",      systemImage: "trophy",                requirement: "Reach a score of 85+"),
        Achievement(id: "score_85",     title: "Score 85+",     systemImage: "star.fill",             requirement: "Reach a score of 85 or above"),
        Achievement(id: "streak_30",    title: "30-Day Streak", systemImage: "clock",                 requirement: "Stay consistent for 30 days straight"),
        Achievement(id: "plus_10",      title: "+10 Points",    systemImage: "chart.bar",             requirement: "Improve score by 10 from baseline"),
    ]

    var earnedAchievements: [Achievement] {
        Self.allAchievements.compactMap { template -> Achievement? in
            guard let earnedDate = earnedDate(for: template.id) else { return nil }
            var a = template
            a.earnedDate = earnedDate
            return a
        }
    }

    var lockedAchievements: [Achievement] {
        let earnedIds = Set(earnedAchievements.map { $0.id })
        return Self.allAchievements.filter { !earnedIds.contains($0.id) }
    }

    private func earnedDate(for id: String) -> Date? {
        switch id {
        case "first_scan":
            return scoreHistory.last?.createdAt
        case "streak_7":
            return streak >= 7 ? scoreHistory.first?.createdAt : nil
        case "score_70":
            guard let top = scoreHistory.max(by: { $0.score < $1.score }), top.score >= 70 else { return nil }
            return top.createdAt
        case "perfect_week":
            return hasPerfectWeek ? Calendar.current.date(byAdding: .day, value: -1, to: Date()) : nil
        case "top_tier":
            guard let top = scoreHistory.max(by: { $0.score < $1.score }), top.score >= 85 else { return nil }
            return top.createdAt
        case "score_85":
            guard let top = scoreHistory.max(by: { $0.score < $1.score }), top.score >= 85 else { return nil }
            return top.createdAt
        case "streak_30":
            return streak >= 30 ? scoreHistory.first?.createdAt : nil
        case "plus_10":
            guard let first = scoreHistory.last, let latest = scoreHistory.first,
                  latest.score - first.score >= 10 else { return nil }
            return latest.createdAt
        default:
            return nil
        }
    }

    private var hasPerfectWeek: Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let today = Date()
        let days = (1...7).compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
        return days.allSatisfy { day in
            let dayTasks = weekTaskHistory.filter { calendar.isDate($0.date, inSameDayAs: day) }
            return !dayTasks.isEmpty && dayTasks.allSatisfy { $0.completed }
        }
    }

    // MARK: - Load

    func load() async {
        isLoading = true
        error = nil
        selectedSlot = defaultSlot()
        guard let userId = SupabaseService.shared.client.auth.currentSession?.user.id else {
            error = "Not signed in"
            isLoading = false
            return
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let sixDaysAgo = calendar.date(byAdding: .day, value: -6, to: Date()) ?? Date()
        do {
            async let analyses  = SupabaseService.shared.fetchAnalysisHistory(userId: userId)
            async let today     = SupabaseService.shared.fetchTasks(userId: userId, date: Date())
            async let week      = SupabaseService.shared.fetchTasksInRange(userId: userId, from: sixDaysAgo, to: Date())
            async let allTime   = SupabaseService.shared.fetchAllTimeTasks(userId: userId)
            async let user      = SupabaseService.shared.fetchUser(id: userId)
            let (a, t, w, at, u) = try await (analyses, today, week, allTime, user)
            scoreHistory    = a
            todayTasks      = t
            weekTaskHistory = w
            allTimeTasks    = at
            streak          = u.streak
        } catch {
            self.error = "Couldn't load your data. Pull to refresh."
        }
        isLoading = false
    }
}
```

- [ ] **Step 4: Run tests (Cmd+U) — confirm they pass**

Expected: all tests in `ProgressViewModelTests` pass.

- [ ] **Step 5: Commit**
```bash
git add "Ascend AI/Ascend AI/Ascend AI/ViewModels/ProgressViewModel.swift" \
        "Ascend AI/Ascend AITests/ProgressViewModelTests.swift"
git commit -m "feat: implement ProgressViewModel with achievements, heatmap, and routine slot logic"
```

---

## Task 4: `WeeklyStripView`

**Files:**
- Create: `Ascend AI/Ascend AI/Views/Progress/WeeklyStripView.swift`

- [ ] **Step 1: Create the file**

```swift
import SwiftUI

struct WeeklyStripView: View {
    let weekDays: [ProgressViewModel.WeekDay]
    let weekOffset: Int
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onDayTap: (Date) -> Void

    private var weekLabel: String {
        guard let first = weekDays.first, let last = weekDays.last else { return "" }
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM d"
        return "\(fmt.string(from: first.date)) – \(fmt.string(from: last.date))"
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text(weekLabel)
                    .font(Theme.Typography.label())
                    .fontWeight(.semibold)
                    .foregroundColor(Theme.Colors.textSecondary)
                Spacer()
                HStack(spacing: 20) {
                    Button(action: onPrevious) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(Theme.Colors.textTertiary)
                    }
                    Button(action: onNext) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(weekOffset == 0 ? Theme.Colors.textTertiary.opacity(0.3) : Theme.Colors.accent)
                    }
                    .disabled(weekOffset == 0)
                }
            }

            HStack(spacing: 6) {
                ForEach(weekDays) { day in
                    DayCellView(day: day)
                        .onTapGesture { onDayTap(day.date) }
                }
            }
        }
        .padding(16)
        .background(Theme.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}

private struct DayCellView: View {
    let day: ProgressViewModel.WeekDay

    var circleBackground: Color {
        switch day.state {
        case .full:    return Theme.Colors.accent
        case .partial: return Theme.Colors.accent.opacity(0.3)
        case .empty:   return Color(hex: "1d1900")
        case .today:   return Color(hex: "2a2200")
        }
    }

    var circleBorder: Color {
        day.state == .today ? Theme.Colors.accent : .clear
    }

    var labelColor: Color {
        switch day.state {
        case .full, .today: return Theme.Colors.accent
        default:            return Theme.Colors.textTertiary
        }
    }

    var body: some View {
        VStack(spacing: 5) {
            Text(day.initial)
                .font(Theme.Typography.caption())
                .fontWeight(.semibold)
                .foregroundColor(labelColor)

            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(circleBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(circleBorder, lineWidth: 1.5)
                    )
                    .aspectRatio(1, contentMode: .fit)

                if day.state == .full {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(Theme.Colors.background)
                } else if day.state == .partial {
                    Text("\(day.completedCount)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Theme.Colors.accent)
                } else if day.state == .today {
                    Circle()
                        .fill(Theme.Colors.accent)
                        .frame(width: 5, height: 5)
                }
            }

            Text(day.state == .today ? "Today" : "\(day.completedCount)/\(day.totalCount)")
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(labelColor)
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    let days = (0..<7).map { i in
        ProgressViewModel.WeekDay(
            id: i,
            date: Calendar.current.date(byAdding: .day, value: i - 6, to: Date())!,
            initial: ["M","T","W","T","F","S","S"][i],
            state: [.full, .partial, .full, .empty, .full, .full, .today][i],
            completedCount: [3, 2, 3, 0, 3, 3, 0][i],
            totalCount: 3
        )
    }
    WeeklyStripView(weekDays: days, weekOffset: 0, onPrevious: {}, onNext: {}, onDayTap: { _ in })
        .padding()
        .background(Theme.Colors.background)
}
```

- [ ] **Step 2: Build (Cmd+B) — confirm no errors**

- [ ] **Step 3: Commit**
```bash
git add "Ascend AI/Ascend AI/Ascend AI/Views/Progress/WeeklyStripView.swift"
git commit -m "feat: add WeeklyStripView with day states and navigation"
```

---

## Task 5: `ProgressScoreCardView`

**Files:**
- Create: `Ascend AI/Ascend AI/Views/Progress/ProgressScoreCardView.swift`

- [ ] **Step 1: Create the file**

```swift
import SwiftUI

struct ProgressScoreCardView: View {
    let currentScore: Int
    let monthDelta: Int?
    let bestScore: Int
    let bestScoreDate: Date?
    let avgScore: Int
    let scoreSeries: [Int]

    private var deltaText: String {
        guard let d = monthDelta else { return "" }
        return d >= 0 ? "+\(d) this month" : "\(d) this month"
    }

    private var deltaColor: Color {
        guard let d = monthDelta else { return Theme.Colors.textTertiary }
        return d > 0 ? Theme.Colors.success : (d < 0 ? Theme.Colors.error : Theme.Colors.textTertiary)
    }

    private var bestDateLabel: String {
        guard let d = bestScoreDate else { return "" }
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM d"
        return fmt.string(from: d)
    }

    var body: some View {
        HStack(spacing: 10) {
            chartCard
            statColumn
        }
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("30-DAY TREND")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(1.5)
                .padding(.bottom, 5)

            Text("\(currentScore)")
                .font(.system(size: 38, weight: .heavy))
                .foregroundColor(Theme.Colors.accent)
                .kerning(-2)
                .padding(.bottom, 2)

            if let _ = monthDelta {
                Text(deltaText)
                    .font(Theme.Typography.caption())
                    .fontWeight(.semibold)
                    .foregroundColor(deltaColor)
                    .padding(.bottom, 10)
            }

            MiniLineChart(scores: scoreSeries)
                .frame(height: 40)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color(hex: "1d1900"), Color(hex: "120f00")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Theme.Colors.accent.opacity(0.16), lineWidth: 1)
        )
    }

    private var statColumn: some View {
        VStack(spacing: 8) {
            StatPillView(label: "BEST", value: "\(bestScore)", sub: bestDateLabel)
            StatPillView(label: "AVG", value: "\(avgScore)", sub: "this month")
        }
        .frame(width: 106)
    }
}

private struct StatPillView: View {
    let label: String
    let value: String
    let sub: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(1.2)
            Text(value)
                .font(.system(size: 22, weight: .heavy))
                .foregroundColor(Theme.Colors.textPrimary)
                .kerning(-1)
                .lineLimit(1)
            Text(sub)
                .font(.system(size: 9))
                .foregroundColor(Theme.Colors.textTertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Theme.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}

private struct MiniLineChart: View {
    let scores: [Int]

    var body: some View {
        GeometryReader { geo in
            let pts = normalizedPoints(in: geo.size)
            ZStack {
                gradientFill(points: pts, size: geo.size)
                linePath(points: pts)
                    .stroke(Theme.Colors.accent,
                            style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                if let last = pts.last {
                    Circle()
                        .fill(Theme.Colors.accent)
                        .frame(width: 6, height: 6)
                        .position(last)
                }
            }
        }
    }

    private func normalizedPoints(in size: CGSize) -> [CGPoint] {
        guard scores.count >= 2,
              let minV = scores.min().map(Double.init),
              let maxV = scores.max().map(Double.init),
              maxV != minV else {
            return scores.indices.map { i in
                CGPoint(x: CGFloat(i) / CGFloat(max(scores.count - 1, 1)) * size.width, y: size.height / 2)
            }
        }
        return scores.indices.map { i in
            let x = CGFloat(i) / CGFloat(scores.count - 1) * size.width
            let y = size.height - CGFloat((Double(scores[i]) - minV) / (maxV - minV)) * size.height
            return CGPoint(x: x, y: y)
        }
    }

    private func linePath(points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        points.dropFirst().forEach { path.addLine(to: $0) }
        return path
    }

    private func gradientFill(points: [CGPoint], size: CGSize) -> some View {
        var path = Path()
        guard let first = points.first, let last = points.last else { return AnyView(EmptyView()) }
        path.move(to: first)
        points.dropFirst().forEach { path.addLine(to: $0) }
        path.addLine(to: CGPoint(x: last.x, y: size.height))
        path.addLine(to: CGPoint(x: first.x, y: size.height))
        path.closeSubpath()
        return AnyView(path.fill(LinearGradient(
            colors: [Theme.Colors.accent.opacity(0.25), Theme.Colors.accent.opacity(0)],
            startPoint: .top, endPoint: .bottom
        )))
    }
}

#Preview {
    ProgressScoreCardView(
        currentScore: 74, monthDelta: 3,
        bestScore: 76, bestScoreDate: Date(),
        avgScore: 72, scoreSeries: [68,70,71,72,73,74]
    )
    .padding()
    .background(Theme.Colors.background)
}
```

- [ ] **Step 2: Build (Cmd+B) — confirm no errors**

- [ ] **Step 3: Commit**
```bash
git add "Ascend AI/Ascend AI/Ascend AI/Views/Progress/ProgressScoreCardView.swift"
git commit -m "feat: add ProgressScoreCardView with mini line chart and stat pills"
```

---

## Task 6: `TaskTipSheet` + `ProgressTaskRowView` + `RoutineCardView`

**Files:**
- Create: `Ascend AI/Ascend AI/Views/Progress/TaskTipSheet.swift`
- Create: `Ascend AI/Ascend AI/Views/Progress/ProgressTaskRowView.swift`
- Create: `Ascend AI/Ascend AI/Views/Progress/RoutineCardView.swift`

- [ ] **Step 1: Create `TaskTipSheet.swift`**

```swift
import SwiftUI

struct TaskTipSheet: View {
    let task: AscendTask

    private var categoryDisplay: String {
        task.category.uppercased() + " · " + task.slot.uppercased()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text(categoryDisplay)
                    .font(Theme.Typography.caption())
                    .foregroundColor(Theme.Colors.accent)
                    .kerning(1.2)
                Text(task.title)
                    .font(Theme.Typography.displaySmall())
                    .fontWeight(.bold)
                    .foregroundColor(Theme.Colors.textPrimary)
            }

            Divider()
                .background(Theme.Colors.divider)

            VStack(alignment: .leading, spacing: 8) {
                Label("What it does", systemImage: "info.circle")
                    .font(Theme.Typography.label())
                    .fontWeight(.semibold)
                    .foregroundColor(Theme.Colors.textSecondary)
                Text(tipBody(for: task))
                    .font(Theme.Typography.bodySmall())
                    .foregroundColor(Theme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 8) {
                Label("When to do it", systemImage: "clock")
                    .font(Theme.Typography.label())
                    .fontWeight(.semibold)
                    .foregroundColor(Theme.Colors.textSecondary)
                Text(task.slot == "morning" ? "Best done in the morning before other skincare or styling steps." : "Best done in the evening as part of your wind-down routine.")
                    .font(Theme.Typography.bodySmall())
                    .foregroundColor(Theme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .padding(24)
        .background(Theme.Colors.background.ignoresSafeArea())
    }

    private func tipBody(for task: AscendTask) -> String {
        // Generic fallback — AI-generated tips would replace this in a future iteration
        "This task targets your \(task.category.lowercased()) routine. Consistent completion compounds over time and directly influences your next analysis score."
    }
}

#Preview {
    TaskTipSheet(task: AscendTask(
        id: UUID(), userId: UUID(),
        category: "Skincare", title: "Apply SPF 50 moisturizer",
        completed: false, date: Date(), slot: "morning"
    ))
}
```

- [ ] **Step 2: Create `ProgressTaskRowView.swift`**

```swift
import SwiftUI

struct ProgressTaskRowView: View {
    let task: AscendTask
    let onInfoTap: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            checkmark
            taskBody
            infoButton
        }
        .padding(.vertical, 11)
        .padding(.horizontal, 16)
    }

    private var checkmark: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5)
                .fill(task.completed ? Theme.Colors.accent : Color.clear)
                .frame(width: 17, height: 17)
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .strokeBorder(
                            task.completed ? Theme.Colors.accent : Theme.Colors.border,
                            lineWidth: 1.5
                        )
                )
            if task.completed {
                Image(systemName: "checkmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(Theme.Colors.background)
            }
        }
        .padding(.top, 1)
    }

    private var taskBody: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(task.title)
                .font(Theme.Typography.bodySmall())
                .fontWeight(.medium)
                .foregroundColor(task.completed ? Theme.Colors.textTertiary : Theme.Colors.textPrimary)
                .strikethrough(task.completed, color: Theme.Colors.textTertiary)
            Text("\(task.category.uppercased()) · \(task.slot.uppercased())")
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(0.3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var infoButton: some View {
        Button(action: onInfoTap) {
            ZStack {
                Circle()
                    .strokeBorder(Theme.Colors.border, lineWidth: 1)
                    .frame(width: 17, height: 17)
                Image(systemName: "info")
                    .font(.system(size: 8, weight: .medium))
                    .foregroundColor(Theme.Colors.textTertiary)
            }
        }
        .padding(.top, 1)
    }
}
```

- [ ] **Step 3: Create `RoutineCardView.swift`**

```swift
import SwiftUI

struct RoutineCardView: View {
    let tasks: [AscendTask]
    let completedCount: Int
    let selectedSlot: ProgressViewModel.RoutineSlot
    let onSlotChange: (ProgressViewModel.RoutineSlot) -> Void

    @State private var tippedTask: AscendTask? = nil

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(tasks.enumerated()), id: \.element.id) { index, task in
                ProgressTaskRowView(task: task, onInfoTap: { tippedTask = task })
                if index < tasks.count - 1 {
                    Rectangle()
                        .fill(Theme.Colors.divider)
                        .frame(height: 0.5)
                        .padding(.horizontal, 16)
                }
            }

            if tasks.isEmpty {
                VStack(spacing: 6) {
                    Text("No \(selectedSlot == .morning ? "morning" : "night") tasks yet.")
                        .font(Theme.Typography.bodySmall())
                        .fontWeight(.medium)
                        .foregroundColor(Theme.Colors.textSecondary)
                    Text("Complete a face scan to generate your routine.")
                        .font(Theme.Typography.caption())
                        .foregroundColor(Theme.Colors.textTertiary)
                        .multilineTextAlignment(.center)
                }
                .padding(20)
            }

            progressFooter
        }
        .background(Theme.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
        .sheet(item: $tippedTask) { task in
            TaskTipSheet(task: task)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }

    private var progressFooter: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color(hex: "2a2200"))
                        .frame(height: 3)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(LinearGradient(
                            colors: [Color(hex: "8a6010"), Theme.Colors.accent],
                            startPoint: .leading, endPoint: .trailing
                        ))
                        .frame(
                            width: tasks.isEmpty ? 0 : geo.size.width * CGFloat(completedCount) / CGFloat(tasks.count),
                            height: 3
                        )
                }
            }
            .frame(height: 3)

            Text("\(completedCount) of \(tasks.count) tasks complete today")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 14)
    }
}

// Helper: make RoutineCardView's pill switcher accessible as a standalone section header view
struct RoutineSlotPicker: View {
    let selectedSlot: ProgressViewModel.RoutineSlot
    let onChange: (ProgressViewModel.RoutineSlot) -> Void

    var body: some View {
        HStack(spacing: 2) {
            ForEach([ProgressViewModel.RoutineSlot.morning, .night], id: \.self) { slot in
                Button(action: { onChange(slot) }) {
                    HStack(spacing: 5) {
                        Image(systemName: slot == .morning ? "sunrise" : "moon")
                            .font(.system(size: 11, weight: .semibold))
                        Text(slot == .morning ? "Morning" : "Night")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .foregroundColor(selectedSlot == slot ? Theme.Colors.accent : Theme.Colors.textTertiary)
                    .background(selectedSlot == slot ? Color(hex: "2a2200") : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
        }
        .padding(2)
        .background(Color(hex: "161616"))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(Color.white.opacity(0.07), lineWidth: 1)
        )
    }
}

#Preview {
    let tasks = [
        AscendTask(id: UUID(), userId: UUID(), category: "Skincare", title: "Apply SPF 50 moisturizer", completed: true, date: Date(), slot: "morning"),
        AscendTask(id: UUID(), userId: UUID(), category: "Skincare", title: "Jade roller — 10 min", completed: true, date: Date(), slot: "morning"),
        AscendTask(id: UUID(), userId: UUID(), category: "Jawline", title: "Gua sha jaw protocol", completed: false, date: Date(), slot: "morning"),
    ]
    RoutineCardView(tasks: tasks, completedCount: 2, selectedSlot: .morning, onSlotChange: { _ in })
        .padding()
        .background(Theme.Colors.background)
}
```

- [ ] **Step 4: Build (Cmd+B) — confirm no errors**

- [ ] **Step 5: Commit**
```bash
git add \
  "Ascend AI/Ascend AI/Ascend AI/Views/Progress/TaskTipSheet.swift" \
  "Ascend AI/Ascend AI/Ascend AI/Views/Progress/ProgressTaskRowView.swift" \
  "Ascend AI/Ascend AI/Ascend AI/Views/Progress/RoutineCardView.swift"
git commit -m "feat: add RoutineCardView with morning/night switcher, task rows, and tip sheet"
```

---

## Task 7: `DayDetailSheet`

**Files:**
- Create: `Ascend AI/Ascend AI/Views/Progress/DayDetailSheet.swift`

- [ ] **Step 1: Create the file**

```swift
import SwiftUI

struct DayDetailSheet: View {
    let date: Date
    let tasks: [AscendTask]

    private var dateTitle: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "EEEE, MMM d"
        return fmt.string(from: date)
    }

    private var completedCount: Int { tasks.filter { $0.completed }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text(dateTitle)
                    .font(Theme.Typography.headingMedium())
                    .fontWeight(.bold)
                    .foregroundColor(Theme.Colors.textPrimary)
                Text("\(completedCount) of \(tasks.count) tasks completed")
                    .font(Theme.Typography.caption())
                    .foregroundColor(Theme.Colors.textTertiary)
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 16)

            if tasks.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "calendar.badge.minus")
                        .font(.system(size: 32, weight: .light))
                        .foregroundColor(Theme.Colors.textTertiary)
                    Text("No tasks recorded for this day.")
                        .font(Theme.Typography.bodySmall())
                        .foregroundColor(Theme.Colors.textTertiary)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(tasks.enumerated()), id: \.element.id) { index, task in
                            readOnlyTaskRow(task: task)
                            if index < tasks.count - 1 {
                                Rectangle()
                                    .fill(Theme.Colors.divider)
                                    .frame(height: 0.5)
                                    .padding(.horizontal, 24)
                            }
                        }
                    }
                    .background(Theme.Colors.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
                    .padding(.horizontal, 16)
                }
            }

            Spacer()
        }
        .background(Theme.Colors.background.ignoresSafeArea())
    }

    private func readOnlyTaskRow(task: AscendTask) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 5)
                    .fill(task.completed ? Theme.Colors.accent : Color.clear)
                    .frame(width: 17, height: 17)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .strokeBorder(task.completed ? Theme.Colors.accent : Theme.Colors.border, lineWidth: 1.5)
                    )
                if task.completed {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(Theme.Colors.background)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(Theme.Typography.bodySmall())
                    .fontWeight(.medium)
                    .foregroundColor(task.completed ? Theme.Colors.textTertiary : Theme.Colors.textPrimary)
                    .strikethrough(task.completed, color: Theme.Colors.textTertiary)
                Text(task.category.uppercased())
                    .font(.system(size: 9, weight: .medium))
                    .foregroundColor(Theme.Colors.textTertiary)
                    .kerning(0.3)
            }
            Spacer()
        }
        .padding(.vertical, 11)
        .padding(.horizontal, 24)
    }
}

#Preview {
    DayDetailSheet(
        date: Date(),
        tasks: [
            AscendTask(id: UUID(), userId: UUID(), category: "Skincare", title: "Apply SPF 50 moisturizer", completed: true, date: Date(), slot: "morning"),
            AscendTask(id: UUID(), userId: UUID(), category: "Jawline", title: "Gua sha jaw protocol", completed: false, date: Date(), slot: "morning"),
        ]
    )
}
```

- [ ] **Step 2: Build (Cmd+B) — confirm no errors**

- [ ] **Step 3: Commit**
```bash
git add "Ascend AI/Ascend AI/Ascend AI/Views/Progress/DayDetailSheet.swift"
git commit -m "feat: add DayDetailSheet for reviewing past day tasks"
```

---

## Task 8: `AchievementsView`

**Files:**
- Create: `Ascend AI/Ascend AI/Views/Progress/AchievementsView.swift`

- [ ] **Step 1: Create the file**

```swift
import SwiftUI

struct AchievementsView: View {
    let earned: [Achievement]
    let locked: [Achievement]

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            earnedSection
            if !locked.isEmpty {
                lockedSection
            }
        }
    }

    private var earnedSection: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(earned) { badge in
                EarnedBadgeTile(badge: badge)
            }
        }
    }

    private var lockedSection: some View {
        VStack(spacing: 0) {
            ForEach(Array(locked.enumerated()), id: \.element.id) { index, badge in
                LockedBadgeRow(badge: badge)
                if index < locked.count - 1 {
                    Rectangle()
                        .fill(Color.white.opacity(0.03))
                        .frame(height: 0.5)
                }
            }
        }
        .padding(.top, 4)
    }
}

private struct EarnedBadgeTile: View {
    let badge: Achievement
    @State private var showDetail = false

    var body: some View {
        Button(action: { showDetail = true }) {
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(hex: "2a2200"))
                        .frame(width: 40, height: 40)
                    Image(systemName: badge.systemImage)
                        .font(.system(size: 20, weight: .regular))
                        .foregroundColor(Theme.Colors.accent)
                }
                Text(badge.title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Theme.Colors.accent)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 13)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .background(Color(hex: "1e1e1e"))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .sheet(isPresented: $showDetail) {
            AchievementDetailSheet(badge: badge)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }
}

private struct LockedBadgeRow: View {
    let badge: Achievement

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 7)
                    .fill(Color(hex: "181818"))
                    .frame(width: 26, height: 26)
                Image(systemName: badge.systemImage)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundColor(Theme.Colors.textTertiary)
            }
            .opacity(0.4)

            Text(badge.title)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(Color(hex: "383838"))

            Spacer()

            Image(systemName: "lock")
                .font(.system(size: 11, weight: .regular))
                .foregroundColor(Theme.Colors.textTertiary)
                .opacity(0.2)
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 4)
    }
}

private struct AchievementDetailSheet: View {
    let badge: Achievement

    private var earnedDateLabel: String {
        guard let d = badge.earnedDate else { return "" }
        let fmt = DateFormatter()
        fmt.dateFormat = "MMMM d, yyyy"
        return fmt.string(from: d)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(hex: "2a2200"))
                        .frame(width: 56, height: 56)
                    Image(systemName: badge.systemImage)
                        .font(.system(size: 28, weight: .regular))
                        .foregroundColor(Theme.Colors.accent)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(badge.title)
                        .font(Theme.Typography.headingMedium())
                        .fontWeight(.bold)
                        .foregroundColor(Theme.Colors.textPrimary)
                    if let _ = badge.earnedDate {
                        Text("Earned \(earnedDateLabel)")
                            .font(Theme.Typography.caption())
                            .foregroundColor(Theme.Colors.accent)
                    }
                }
            }

            Divider().background(Theme.Colors.divider)

            Text(badge.requirement)
                .font(Theme.Typography.bodySmall())
                .foregroundColor(Theme.Colors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
        }
        .padding(24)
        .background(Theme.Colors.background.ignoresSafeArea())
    }
}

#Preview {
    let earned = [
        Achievement(id: "first_scan", title: "First Scan", systemImage: "person.crop.rectangle", requirement: "Upload your first photo", earnedDate: Date()),
        Achievement(id: "streak_7", title: "7-Day Streak", systemImage: "chart.line.uptrend.xyaxis", requirement: "Stay consistent for 7 days", earnedDate: Date()),
        Achievement(id: "score_70", title: "Score 70+", systemImage: "star", requirement: "Reach a score of 70+", earnedDate: Date()),
        Achievement(id: "perfect_week", title: "Perfect Week", systemImage: "briefcase", requirement: "All tasks every day for a week", earnedDate: Date()),
    ]
    let locked = [
        Achievement(id: "top_tier", title: "Top Tier", systemImage: "trophy", requirement: "Reach a score of 85+"),
        Achievement(id: "streak_30", title: "30-Day Streak", systemImage: "clock", requirement: "Stay consistent for 30 days"),
    ]
    ScrollView {
        AchievementsView(earned: earned, locked: locked)
            .padding()
    }
    .background(Theme.Colors.background)
}
```

- [ ] **Step 2: Build (Cmd+B) — confirm no errors**

- [ ] **Step 3: Commit**
```bash
git add "Ascend AI/Ascend AI/Ascend AI/Views/Progress/AchievementsView.swift"
git commit -m "feat: add AchievementsView with earned grid, locked list, and detail sheet"
```

---

## Task 9: `HeatmapView`

**Files:**
- Create: `Ascend AI/Ascend AI/Views/Progress/HeatmapView.swift`

- [ ] **Step 1: Create the file**

```swift
import SwiftUI

struct HeatmapView: View {
    let days: [ProgressViewModel.HeatmapDay]

    private static let cellSize: CGFloat = 10
    private static let cellSpacing: CGFloat = 3

    private var weeks: [[ProgressViewModel.HeatmapDay]] {
        guard !days.isEmpty else { return [] }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        // Pad start so first day lands on correct weekday (Mon = 0)
        let firstWeekday = (calendar.component(.weekday, from: days[0].date) + 5) % 7
        var result: [[ProgressViewModel.HeatmapDay]] = []
        var week: [ProgressViewModel.HeatmapDay] = []
        // Prepend empty slots for partial first week
        for _ in 0..<firstWeekday {
            week.append(ProgressViewModel.HeatmapDay(id: UUID().uuidString, date: Date.distantPast, level: -1))
        }
        for day in days {
            week.append(day)
            if week.count == 7 {
                result.append(week)
                week = []
            }
        }
        if !week.isEmpty {
            while week.count < 7 {
                week.append(ProgressViewModel.HeatmapDay(id: UUID().uuidString, date: Date.distantPast, level: -1))
            }
            result.append(week)
        }
        return result
    }

    private var monthLabels: [(String, Int)] {
        guard !weeks.isEmpty else { return [] }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        var result: [(String, Int)] = []
        var lastMonth = -1
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM"
        for (index, week) in weeks.enumerated() {
            let firstReal = week.first(where: { $0.level >= 0 })
            guard let day = firstReal else { continue }
            let month = calendar.component(.month, from: day.date)
            if month != lastMonth {
                result.append((fmt.string(from: day.date), index))
                lastMonth = month
            }
        }
        return result
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("ALL TIME · TASK COMPLETION")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(1.2)
                .padding(.bottom, 12)

            ScrollView(.horizontal, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 4) {
                    // Month labels
                    monthLabelRow

                    HStack(alignment: .top, spacing: 0) {
                        // Day labels
                        VStack(alignment: .trailing, spacing: Self.cellSpacing) {
                            ForEach(["M", "", "W", "", "F", "", "S"], id: \.self) { label in
                                Text(label)
                                    .font(.system(size: 7))
                                    .foregroundColor(Theme.Colors.textTertiary.opacity(0.5))
                                    .frame(width: 10, height: Self.cellSize)
                            }
                        }
                        .padding(.trailing, 4)

                        // Grid
                        HStack(alignment: .top, spacing: Self.cellSpacing) {
                            ForEach(Array(weeks.enumerated()), id: \.offset) { _, week in
                                VStack(spacing: Self.cellSpacing) {
                                    ForEach(week) { day in
                                        RoundedRectangle(cornerRadius: 2)
                                            .fill(cellColor(level: day.level))
                                            .frame(width: Self.cellSize, height: Self.cellSize)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.bottom, 4)
            }

            // Legend
            HStack(spacing: 4) {
                Spacer()
                Text("Less")
                    .font(.system(size: 9))
                    .foregroundColor(Theme.Colors.textTertiary.opacity(0.5))
                ForEach([0, 1, 2, 3], id: \.self) { level in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(cellColor(level: level))
                        .frame(width: 8, height: 8)
                }
                Text("More")
                    .font(.system(size: 9))
                    .foregroundColor(Theme.Colors.textTertiary.opacity(0.5))
            }
            .padding(.top, 10)
        }
        .padding(16)
        .background(Theme.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private var monthLabelRow: some View {
        ZStack(alignment: .topLeading) {
            // Invisible spacer to match grid width
            HStack(spacing: Self.cellSpacing) {
                ForEach(Array(weeks.enumerated()), id: \.offset) { _, _ in
                    Color.clear.frame(width: Self.cellSize)
                }
            }
            .padding(.leading, 14 + 4) // day labels width + gap

            HStack(spacing: 0) {
                // Offset for day labels
                Color.clear.frame(width: 14 + 4)
                ForEach(monthLabels, id: \.1) { label, colIndex in
                    let offset = CGFloat(colIndex) * (Self.cellSize + Self.cellSpacing)
                    Text(label)
                        .font(.system(size: 8))
                        .foregroundColor(Theme.Colors.textTertiary.opacity(0.5))
                        .offset(x: offset)
                        .frame(width: 0, alignment: .leading)
                }
            }
        }
        .frame(height: 12)
    }

    private func cellColor(level: Int) -> Color {
        switch level {
        case -1: return .clear
        case 0:  return Color(hex: "1e1e1e")
        case 1:  return Theme.Colors.accent.opacity(0.22)
        case 2:  return Theme.Colors.accent.opacity(0.5)
        case 3:  return Theme.Colors.accent
        default: return .clear
        }
    }
}

#Preview {
    let calendar = Calendar.current
    let today = Date()
    let days: [ProgressViewModel.HeatmapDay] = (0..<90).reversed().map { offset in
        let date = calendar.date(byAdding: .day, value: -offset, to: today)!
        let fmt = ISO8601DateFormatter()
        fmt.formatOptions = [.withFullDate]
        return ProgressViewModel.HeatmapDay(id: fmt.string(from: date), date: date, level: Int.random(in: 0...3))
    }
    HeatmapView(days: days)
        .padding()
        .background(Theme.Colors.background)
}
```

- [ ] **Step 2: Build (Cmd+B) — confirm no errors**

- [ ] **Step 3: Commit**
```bash
git add "Ascend AI/Ascend AI/Ascend AI/Views/Progress/HeatmapView.swift"
git commit -m "feat: add HeatmapView with GitHub-style contribution grid"
```

---

## Task 10: `ProgressScreenView` — wire everything together

**Files:**
- Modify: `Ascend AI/Ascend AI/Views/Progress/ProgressScreenView.swift`

- [ ] **Step 1: Replace the placeholder**

```swift
import SwiftUI

struct ProgressScreenView: View {
    @Environment(ProgressViewModel.self) private var viewModel
    @State private var weekOffset: Int = 0
    @State private var selectedDay: Date? = nil

    var body: some View {
        ZStack(alignment: .top) {
            Theme.Colors.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    header
                        .padding(.horizontal, 20)
                        .padding(.top, 14)
                        .padding(.bottom, 10)

                    if viewModel.isLoading {
                        shimmer
                    } else {
                        feed
                    }
                }
            }
            .refreshable { await viewModel.load() }

            if let error = viewModel.error {
                errorBanner(message: error)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .padding(.top, 8)
            }
        }
        .task { await viewModel.load() }
        .sheet(item: $selectedDay.toIdentifiableDate()) { wrapper in
            DayDetailSheet(date: wrapper.date, tasks: viewModel.tasks(for: wrapper.date))
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Text("Progress.")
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
        VStack(spacing: 10) {
            // This Week
            sectionLabel("This Week")
            WeeklyStripView(
                weekDays: viewModel.weekDays,
                weekOffset: weekOffset,
                onPrevious: { weekOffset -= 1 },
                onNext: { if weekOffset < 0 { weekOffset += 1 } },
                onDayTap: { selectedDay = $0 }
            )
            .padding(.horizontal, 16)

            Text("Tap any day to review that day's tasks")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary.opacity(0.5))
                .italic()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)

            // Score
            sectionLabel("Score")
            ProgressScoreCardView(
                currentScore: viewModel.currentScore,
                monthDelta: viewModel.scoreMonthDelta,
                bestScore: viewModel.bestScore,
                bestScoreDate: viewModel.bestScoreDate,
                avgScore: viewModel.avgScore,
                scoreSeries: viewModel.scoreSeries
            )
            .padding(.horizontal, 16)

            // Routine
            HStack {
                sectionLabelView("Routine")
                Spacer()
                RoutineSlotPicker(
                    selectedSlot: viewModel.selectedSlot,
                    onChange: { viewModel.selectedSlot = $0 }
                )
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 7)

            RoutineCardView(
                tasks: viewModel.filteredTasks,
                completedCount: viewModel.filteredTasksCompletedCount,
                selectedSlot: viewModel.selectedSlot,
                onSlotChange: { viewModel.selectedSlot = $0 }
            )
            .padding(.horizontal, 16)

            // Achievements
            sectionLabel("Achievements")
            if !viewModel.earnedAchievements.isEmpty {
                Text("EARNED")
                    .font(Theme.Typography.caption())
                    .fontWeight(.semibold)
                    .foregroundColor(Theme.Colors.textTertiary)
                    .kerning(1.2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                AchievementsView(
                    earned: viewModel.earnedAchievements,
                    locked: []
                )
                .padding(.horizontal, 16)

                if !viewModel.lockedAchievements.isEmpty {
                    Text("LOCKED")
                        .font(Theme.Typography.caption())
                        .fontWeight(.semibold)
                        .foregroundColor(Theme.Colors.textTertiary.opacity(0.4))
                        .kerning(1.2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                    AchievementsView(
                        earned: [],
                        locked: viewModel.lockedAchievements
                    )
                    .padding(.horizontal, 16)
                }
            } else {
                Text("Complete your first scan to start earning achievements.")
                    .font(Theme.Typography.bodySmall())
                    .foregroundColor(Theme.Colors.textTertiary)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
            }

            // Activity History
            sectionLabel("Activity History")
            HeatmapView(days: viewModel.heatmapData)
                .padding(.horizontal, 16)
        }
        .padding(.bottom, 16)
    }

    // MARK: - Shimmer

    private var shimmer: some View {
        VStack(spacing: 10) {
            ForEach(0..<4, id: \.self) { _ in
                RoundedRectangle(cornerRadius: Theme.Radius.card)
                    .fill(Theme.Colors.surfaceElevated)
                    .frame(height: 90)
                    .overlay(ShimmerOverlay())
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Helpers

    private func sectionLabel(_ text: String) -> some View {
        HStack {
            sectionLabelView(text)
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 7)
    }

    private func sectionLabelView(_ text: String) -> some View {
        Text(text.uppercased())
            .font(Theme.Typography.caption())
            .fontWeight(.semibold)
            .foregroundColor(Theme.Colors.textTertiary)
            .kerning(1.8)
    }

    private func errorBanner(message: String) -> some View {
        Text(message)
            .font(Theme.Typography.caption())
            .foregroundColor(Theme.Colors.textPrimary)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Theme.Colors.error.opacity(0.85))
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.small))
            .padding(.horizontal, 20)
    }
}

// MARK: - Sheet helper for optional Date

private struct IdentifiableDate: Identifiable {
    let id = UUID()
    let date: Date
}

private extension Binding where Value == Date? {
    func toIdentifiableDate() -> Binding<IdentifiableDate?> {
        Binding<IdentifiableDate?>(
            get: { wrappedValue.map { IdentifiableDate(date: $0) } },
            set: { wrappedValue = $0?.date }
        )
    }
}

#Preview {
    let vm = ProgressViewModel()
    return ProgressScreenView()
        .environment(vm)
}
```

- [ ] **Step 2: Wire `ProgressViewModel` into `ContentView` environment**

Open `Ascend AI/Ascend AI/ContentView.swift`. Add `@State private var progressViewModel = ProgressViewModel()` alongside the existing `dashboardViewModel`, and pass it via `.environment(progressViewModel)` on the `ProgressScreenView` tab, matching the pattern used for `DashboardViewModel`.

- [ ] **Step 3: Build (Cmd+B) — confirm no errors**

- [ ] **Step 4: Run on iPhone 15 Pro simulator (Cmd+R)**

Manual checks:
- [ ] Progress tab opens, shows shimmer while loading
- [ ] Weekly strip renders, day tap opens `DayDetailSheet`
- [ ] Score card shows line chart and stat pills
- [ ] Routine section defaults to correct slot based on time of day
- [ ] Pill switches between Morning/Night, task list updates
- [ ] ⓘ button opens `TaskTipSheet`
- [ ] Achievements earned grid shows gold tiles, tap opens detail
- [ ] Locked badges render as muted flat rows
- [ ] Heatmap renders without clipping
- [ ] Pull-to-refresh reloads data

- [ ] **Step 5: Commit**
```bash
git add \
  "Ascend AI/Ascend AI/Ascend AI/Views/Progress/ProgressScreenView.swift" \
  "Ascend AI/Ascend AI/ContentView.swift"
git commit -m "feat: wire up ProgressScreenView with all subviews and environment"
```

---

## Self-Review

**Spec coverage check:**
- ✅ Header with date — Task 10
- ✅ Weekly day strip with M-S, states, navigation — Task 4
- ✅ Tap day → DayDetailSheet — Tasks 7 + 10
- ✅ 30-day score chart + best/avg pills — Task 5
- ✅ Morning/night pill switcher, time-aware default — Tasks 3 + 6
- ✅ Task rows with category tag + ⓘ tip button — Task 6
- ✅ Completion bar in routine card — Task 6
- ✅ Earned achievement grid (uniform 3-col, no borders) — Task 8
- ✅ Locked achievements as muted flat list — Task 8
- ✅ Tap badge → detail sheet with date — Task 8
- ✅ Heatmap at bottom — Task 9
- ✅ ProgressViewModel with all derived properties — Task 3
- ✅ `fetchAllTimeTasks` on SupabaseService — Task 2
- ✅ `slot` field on AscendTask — Task 1
- ✅ No emojis, SF Symbols only — all tasks
- ✅ All styles from Theme.swift — all tasks

**Type consistency:**
- `ProgressViewModel.RoutineSlot` used consistently in Tasks 3, 6, 10
- `ProgressViewModel.WeekDay` used in Tasks 3, 4
- `ProgressViewModel.HeatmapDay` used in Tasks 3, 9
- `Achievement` struct defined in Task 3, used in Tasks 8, 10
- `RoutineSlotPicker` defined in Task 6, used in Task 10
