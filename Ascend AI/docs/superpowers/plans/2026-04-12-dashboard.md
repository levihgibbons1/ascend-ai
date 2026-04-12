# Dashboard Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the "Coming Soon" DashboardView placeholder with a fully functional card-feed dashboard showing score, streak, daily tasks, sparkline, and next-analysis countdown, wrapped in a persistent tab bar.

**Architecture:** `DashboardViewModel` (`@Observable`) owns all state and is injected via `.environment()` from `ContentView`. Five extracted card components receive data as parameters and have no ViewModel dependency. `DashboardView` assembles the components in a `ScrollView`. `ContentView` wraps the app in a `TabView` once onboarding completes.

**Tech Stack:** Swift 5.9 / SwiftUI (iOS 17+), `@Observable`, `async/await`, Supabase Swift SDK, XCTest

---

## File Map

| Action | Path |
|--------|------|
| Modify | `Ascend AI/Ascend AI/Services/SupabaseService.swift` |
| Modify | `Ascend AI/Ascend AI/ViewModels/DashboardViewModel.swift` |
| Modify | `Ascend AI/Ascend AI/Views/Dashboard/DashboardView.swift` |
| Modify | `Ascend AI/Ascend AI/ContentView.swift` |
| Create | `Ascend AI/Ascend AI/Views/Dashboard/ScoreCardView.swift` |
| Create | `Ascend AI/Ascend AI/Views/Dashboard/StreakCardView.swift` |
| Create | `Ascend AI/Ascend AI/Views/Dashboard/TasksCardView.swift` |
| Create | `Ascend AI/Ascend AI/Views/Dashboard/SparklineView.swift` |
| Create | `Ascend AI/Ascend AI/Views/Dashboard/NextAnalysisCardView.swift` |
| Create | `Ascend AI/Ascend AI/Views/Progress/ProgressScreenView.swift` |
| Create | `Ascend AI/Ascend AI/Views/Settings/SettingsView.swift` |
| Create | `Ascend AI/Ascend AITests/DashboardViewModelTests.swift` |

---

## Task 1: SupabaseService — add two fetch methods

**Files:**
- Modify: `Ascend AI/Ascend AI/Services/SupabaseService.swift`

The dashboard needs analysis history (for sparkline + score delta) and tasks across a date range (for streak dots). Both are missing from `SupabaseService`.

- [ ] **Step 1: Add `fetchAnalysisHistory` and `fetchTasksInRange` to SupabaseService**

Open `Ascend AI/Ascend AI/Services/SupabaseService.swift` and add these two methods inside the class body, after `fetchLatestAnalysis`:

```swift
func fetchAnalysisHistory(userId: UUID, limit: Int = 30) async throws -> [Analysis] {
    try await client
        .from("analyses")
        .select()
        .eq("user_id", value: userId.uuidString)
        .order("created_at", ascending: false)
        .limit(limit)
        .execute()
        .value
}

func fetchTasksInRange(userId: UUID, from: Date, to: Date) async throws -> [AscendTask] {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withFullDate]
    formatter.timeZone = TimeZone(identifier: "UTC")
    return try await client
        .from("tasks")
        .select()
        .eq("user_id", value: userId.uuidString)
        .gte("date", value: formatter.string(from: from))
        .lte("date", value: formatter.string(from: to))
        .execute()
        .value
}
```

- [ ] **Step 2: Build to confirm no compile errors**

In Xcode: `Cmd+B`. Expected: Build Succeeded.

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI/Services/SupabaseService.swift"
git commit -m "feat: add fetchAnalysisHistory and fetchTasksInRange to SupabaseService"
```

---

## Task 2: DashboardViewModel — full implementation

**Files:**
- Modify: `Ascend AI/Ascend AI/ViewModels/DashboardViewModel.swift`
- Create: `Ascend AI/Ascend AITests/DashboardViewModelTests.swift`

> **If `Ascend AITests` target does not exist:** In Xcode, File → New → Target → Unit Testing Bundle → name it `Ascend AITests`. Set the target to test `Ascend AI`.

- [ ] **Step 1: Write failing tests first**

Create `Ascend AI/Ascend AITests/DashboardViewModelTests.swift`:

```swift
import XCTest
@testable import Ascend_AI

final class DashboardViewModelTests: XCTestCase {

    // MARK: - currentScore

    func testCurrentScoreFromFirstAnalysis() {
        let vm = DashboardViewModel()
        vm.scoreHistory = [makeAnalysis(score: 74), makeAnalysis(score: 71)]
        XCTAssertEqual(vm.currentScore, 74)
    }

    func testCurrentScoreIsZeroWhenEmpty() {
        let vm = DashboardViewModel()
        XCTAssertEqual(vm.currentScore, 0)
    }

    // MARK: - scoreDelta

    func testScoreDeltaPositive() {
        let vm = DashboardViewModel()
        vm.scoreHistory = [makeAnalysis(score: 77), makeAnalysis(score: 74)]
        XCTAssertEqual(vm.scoreDelta, 3)
    }

    func testScoreDeltaNegative() {
        let vm = DashboardViewModel()
        vm.scoreHistory = [makeAnalysis(score: 70), makeAnalysis(score: 74)]
        XCTAssertEqual(vm.scoreDelta, -4)
    }

    func testScoreDeltaNilWithOneEntry() {
        let vm = DashboardViewModel()
        vm.scoreHistory = [makeAnalysis(score: 74)]
        XCTAssertNil(vm.scoreDelta)
    }

    func testScoreDeltaNilWhenEmpty() {
        let vm = DashboardViewModel()
        XCTAssertNil(vm.scoreDelta)
    }

    // MARK: - weekDotStates

    func testTodayDotCompleteWhenAllTasksDone() {
        let vm = DashboardViewModel()
        let today = Date()
        vm.weekTaskHistory = [
            makeTask(date: today, completed: true),
            makeTask(date: today, completed: true)
        ]
        XCTAssertEqual(vm.weekDotStates[6], .complete)
    }

    func testTodayDotInProgressWhenSomePending() {
        let vm = DashboardViewModel()
        let today = Date()
        vm.weekTaskHistory = [
            makeTask(date: today, completed: true),
            makeTask(date: today, completed: false)
        ]
        XCTAssertEqual(vm.weekDotStates[6], .today)
    }

    func testTodayDotTodayWhenNoTasks() {
        let vm = DashboardViewModel()
        XCTAssertEqual(vm.weekDotStates[6], .today)
    }

    func testPastDayCompleteWhenAllDone() {
        let vm = DashboardViewModel()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let yesterday = calendar.date(byAdding: .day, value: -1, to: Date())!
        vm.weekTaskHistory = [
            makeTask(date: yesterday, completed: true),
            makeTask(date: yesterday, completed: true)
        ]
        XCTAssertEqual(vm.weekDotStates[5], .complete)
    }

    func testPastDayMissedWhenIncomplete() {
        let vm = DashboardViewModel()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let yesterday = calendar.date(byAdding: .day, value: -1, to: Date())!
        vm.weekTaskHistory = [
            makeTask(date: yesterday, completed: false)
        ]
        XCTAssertEqual(vm.weekDotStates[5], .missed)
    }

    func testPastDayMissedWhenNoTasks() {
        let vm = DashboardViewModel()
        XCTAssertEqual(vm.weekDotStates[5], .missed)
    }

    // MARK: - daysSinceLastAnalysis

    func testDaysSinceLastAnalysisZeroWhenToday() {
        let vm = DashboardViewModel()
        vm.scoreHistory = [makeAnalysis(score: 74, createdAt: Date())]
        XCTAssertEqual(vm.daysSinceLastAnalysis, 0)
    }

    func testDaysSinceLastAnalysisNilWhenNoHistory() {
        let vm = DashboardViewModel()
        XCTAssertNil(vm.daysSinceLastAnalysis)
    }

    // MARK: - Helpers

    private func makeAnalysis(score: Int, createdAt: Date = Date()) -> Analysis {
        Analysis(
            id: UUID(),
            userId: UUID(),
            score: score,
            feedback: AnalysisFeedback(strengths: [], improvements: [], summary: ""),
            imageUrl: "",
            createdAt: createdAt
        )
    }

    private func makeTask(date: Date, completed: Bool) -> AscendTask {
        AscendTask(
            id: UUID(),
            userId: UUID(),
            category: "Skincare",
            title: "Test task",
            completed: completed,
            date: date
        )
    }
}
```

- [ ] **Step 2: Run tests — confirm they fail**

In Xcode: `Cmd+U`. Expected: multiple failures with "use of unresolved identifier 'DashboardViewModel'" and missing properties.

- [ ] **Step 3: Implement DashboardViewModel**

Replace the entire contents of `Ascend AI/Ascend AI/ViewModels/DashboardViewModel.swift`:

```swift
import Foundation

@Observable
final class DashboardViewModel {
    var tasks: [AscendTask] = []
    var streak: Int = 0
    var scoreHistory: [Analysis] = []
    var weekTaskHistory: [AscendTask] = []
    var isLoading: Bool = false
    var error: String? = nil
    var hasSeenDashboard: Bool = UserDefaults.standard.bool(forKey: "hasSeenDashboard")

    var currentScore: Int {
        scoreHistory.first?.score ?? 0
    }

    var scoreDelta: Int? {
        guard scoreHistory.count >= 2 else { return nil }
        return scoreHistory[0].score - scoreHistory[1].score
    }

    var daysSinceLastAnalysis: Int? {
        guard let latest = scoreHistory.first else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar.dateComponents([.day], from: latest.createdAt, to: Date()).day
    }

    var weekDotStates: [DotState] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let today = Date()
        return (0..<7).map { index in
            let daysBack = 6 - index
            guard let day = calendar.date(byAdding: .day, value: -daysBack, to: today) else {
                return .missed
            }
            let dayTasks = weekTaskHistory.filter {
                calendar.isDate($0.date, inSameDayAs: day)
            }
            if daysBack == 0 {
                guard !dayTasks.isEmpty else { return .today }
                return dayTasks.allSatisfy { $0.completed } ? .complete : .today
            } else {
                return (!dayTasks.isEmpty && dayTasks.allSatisfy { $0.completed }) ? .complete : .missed
            }
        }
    }

    enum DotState: Equatable {
        case complete, today, missed
    }

    func load() async {
        guard let userId = SupabaseService.shared.client.auth.currentSession?.user.id else {
            error = "Not signed in"
            return
        }
        isLoading = true
        error = nil
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let sixDaysAgo = calendar.date(byAdding: .day, value: -6, to: Date()) ?? Date()
        do {
            async let analyses = SupabaseService.shared.fetchAnalysisHistory(userId: userId)
            async let todayTasks = SupabaseService.shared.fetchTasks(userId: userId, date: Date())
            async let user = SupabaseService.shared.fetchUser(id: userId)
            async let weekTasks = SupabaseService.shared.fetchTasksInRange(userId: userId, from: sixDaysAgo, to: Date())
            let (fetchedAnalyses, fetchedTasks, fetchedUser, fetchedWeekTasks) = try await (analyses, todayTasks, user, weekTasks)
            scoreHistory = fetchedAnalyses
            tasks = fetchedTasks
            streak = fetchedUser.streak
            weekTaskHistory = fetchedWeekTasks
        } catch {
            self.error = "Couldn't load your data. Pull to refresh."
        }
        isLoading = false
    }

    func toggleTask(_ task: AscendTask) async {
        guard let index = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[index].completed.toggle()
        do {
            try await SupabaseService.shared.updateTaskCompletion(
                taskId: task.id,
                completed: tasks[index].completed
            )
        } catch {
            tasks[index].completed.toggle()
            self.error = "Couldn't update task. Try again."
        }
    }

    func markDashboardSeen() {
        UserDefaults.standard.set(true, forKey: "hasSeenDashboard")
        hasSeenDashboard = true
    }
}
```

- [ ] **Step 4: Run tests — confirm they pass**

`Cmd+U`. Expected: all DashboardViewModelTests pass.

- [ ] **Step 5: Commit**

```bash
git add "Ascend AI/Ascend AI/ViewModels/DashboardViewModel.swift" \
        "Ascend AI/Ascend AITests/DashboardViewModelTests.swift"
git commit -m "feat: implement DashboardViewModel with score, streak, task toggle logic"
```

---

## Task 3: ScoreCardView

**Files:**
- Create: `Ascend AI/Ascend AI/Views/Dashboard/ScoreCardView.swift`

- [ ] **Step 1: Create ScoreCardView**

Create `Ascend AI/Ascend AI/Views/Dashboard/ScoreCardView.swift`:

```swift
import SwiftUI

struct ScoreCardView: View {
    let score: Int
    let delta: Int?
    let avgScore: Int

    private var deltaText: String {
        guard let delta else { return "" }
        return delta >= 0 ? "+\(delta) this week" : "\(delta) this week"
    }

    private var deltaColor: Color {
        guard let delta else { return Theme.Colors.textTertiary }
        if delta > 0 { return Theme.Colors.success }
        if delta < 0 { return Theme.Colors.error }
        return Theme.Colors.textTertiary
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .bottom, spacing: 16) {
                Text("\(score)")
                    .font(Theme.Typography.displayLarge())
                    .foregroundColor(Theme.Colors.accent)
                    .kerning(-3)

                VStack(alignment: .leading, spacing: 4) {
                    Text("APPEARANCE")
                        .font(Theme.Typography.caption())
                        .foregroundColor(Theme.Colors.textTertiary)
                        .kerning(1.5)
                    if let delta {
                        Text(deltaText)
                            .font(Theme.Typography.bodySmall())
                            .fontWeight(.semibold)
                            .foregroundColor(deltaColor)
                    }
                }
                .padding(.bottom, 8)
            }
            .padding(.bottom, 16)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(hex: "#2a2000"))
                        .frame(height: 3)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "#8a6010"), Theme.Colors.accent],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * CGFloat(score) / 100, height: 3)
                }
            }
            .frame(height: 3)
            .padding(.bottom, 5)

            HStack {
                Text("0")
                Spacer()
                Text("Avg \(avgScore)")
                Spacer()
                Text("100")
            }
            .font(Theme.Typography.caption())
            .foregroundColor(Theme.Colors.textTertiary)
        }
        .padding(22)
        .background(
            LinearGradient(
                colors: [Color(hex: "#1d1900"), Color(hex: "#120f00")],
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
}

#Preview {
    VStack(spacing: 16) {
        ScoreCardView(score: 74, delta: 3, avgScore: 61)
        ScoreCardView(score: 58, delta: -2, avgScore: 61)
        ScoreCardView(score: 61, delta: nil, avgScore: 61)
    }
    .padding()
    .background(Color(hex: "#0a0a0a"))
}
```

- [ ] **Step 2: Build and verify preview renders correctly**

`Cmd+B`, then open the preview canvas. Confirm: gold number, progress bar, delta label.

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI/Views/Dashboard/ScoreCardView.swift"
git commit -m "feat: add ScoreCardView"
```

---

## Task 4: StreakCardView

**Files:**
- Create: `Ascend AI/Ascend AI/Views/Dashboard/StreakCardView.swift`

- [ ] **Step 1: Create StreakCardView**

Create `Ascend AI/Ascend AI/Views/Dashboard/StreakCardView.swift`:

```swift
import SwiftUI

struct StreakCardView: View {
    let streak: Int
    let dotStates: [DashboardViewModel.DotState]

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text("\(streak)")
                        .font(.system(size: 40, weight: .heavy, design: .default))
                        .foregroundColor(Theme.Colors.textPrimary)
                        .kerning(-2)
                    Text("days")
                        .font(Theme.Typography.bodySmall())
                        .fontWeight(.semibold)
                        .foregroundColor(Theme.Colors.textSecondary)
                }
                Text("CONSISTENT")
                    .font(Theme.Typography.caption())
                    .foregroundColor(Theme.Colors.textTertiary)
                    .kerning(1.2)
            }

            Spacer()

            HStack(spacing: 6) {
                ForEach(dotStates.indices, id: \.self) { index in
                    DotView(state: dotStates[index])
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(Theme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}

private struct DotView: View {
    let state: DashboardViewModel.DotState

    var body: some View {
        Circle()
            .fill(fill)
            .frame(width: 10, height: 10)
            .overlay(
                Circle()
                    .strokeBorder(stroke, lineWidth: 1.5)
            )
            .shadow(color: state == .complete ? Theme.Colors.accent.opacity(0.4) : .clear, radius: 3)
    }

    private var fill: Color {
        switch state {
        case .complete: return Theme.Colors.accent
        case .today:    return Color(hex: "#2a2200")
        case .missed:   return Color(hex: "#222222")
        }
    }

    private var stroke: Color {
        switch state {
        case .complete: return Theme.Colors.accent
        case .today:    return Theme.Colors.accent
        case .missed:   return Color(hex: "#333333")
        }
    }
}

#Preview {
    let states: [DashboardViewModel.DotState] = [.complete, .complete, .complete, .complete, .complete, .complete, .today]
    StreakCardView(streak: 12, dotStates: states)
        .padding()
        .background(Color(hex: "#0a0a0a"))
}
```

- [ ] **Step 2: Build and check preview**

`Cmd+B`. Confirm: streak number left, 7 dots right, today dot outlined.

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI/Views/Dashboard/StreakCardView.swift"
git commit -m "feat: add StreakCardView with 7-day dot history"
```

---

## Task 5: SparklineView

**Files:**
- Create: `Ascend AI/Ascend AI/Views/Dashboard/SparklineView.swift`

- [ ] **Step 1: Create SparklineView**

Create `Ascend AI/Ascend AI/Views/Dashboard/SparklineView.swift`:

```swift
import SwiftUI

struct SparklineView: View {
    let scores: [Int]

    private var trendLabel: String {
        guard scores.count >= 2 else { return "—" }
        let delta = scores[0] - scores[scores.count - 1]
        if delta > 0 { return "Trending up" }
        if delta < 0 { return "Trending down" }
        return "Holding steady"
    }

    private var trendColor: Color {
        guard scores.count >= 2 else { return Theme.Colors.textTertiary }
        let delta = scores[0] - scores[scores.count - 1]
        if delta > 0 { return Theme.Colors.success }
        if delta < 0 { return Theme.Colors.error }
        return Theme.Colors.textTertiary
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("30-DAY TREND")
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
                .kerning(1.5)

            sparkline
                .frame(height: 38)

            Text(trendLabel)
                .font(Theme.Typography.caption())
                .fontWeight(.semibold)
                .foregroundColor(trendColor)
        }
        .padding(14)
        .background(Theme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var sparkline: some View {
        if scores.count < 2 {
            HStack {
                Spacer()
                Text("—")
                    .font(Theme.Typography.bodySmall())
                    .foregroundColor(Theme.Colors.textTertiary)
                Spacer()
            }
        } else {
            GeometryReader { geo in
                let points = normalizedPoints(in: geo.size)
                ZStack {
                    gradientFill(points: points, size: geo.size)
                    linePath(points: points)
                        .stroke(
                            Theme.Colors.accent,
                            style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)
                        )
                    if let last = points.last {
                        Circle()
                            .fill(Theme.Colors.accent)
                            .frame(width: 6, height: 6)
                            .position(last)
                    }
                }
            }
        }
    }

    private func normalizedPoints(in size: CGSize) -> [CGPoint] {
        let reversed = scores.reversed().map { Double($0) }
        guard let minVal = reversed.min(), let maxVal = reversed.max(), maxVal != minVal else {
            return reversed.enumerated().map { i, _ in
                CGPoint(x: CGFloat(i) / CGFloat(reversed.count - 1) * size.width,
                        y: size.height / 2)
            }
        }
        return reversed.enumerated().map { i, score in
            let x = CGFloat(i) / CGFloat(reversed.count - 1) * size.width
            let y = size.height - CGFloat((score - minVal) / (maxVal - minVal)) * size.height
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
        let path = fillPath(points: points, size: size)
        return path
            .fill(
                LinearGradient(
                    colors: [Theme.Colors.accent.opacity(0.25), Theme.Colors.accent.opacity(0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
    }

    private func fillPath(points: [CGPoint], size: CGSize) -> Path {
        var path = Path()
        guard let first = points.first, let last = points.last else { return path }
        path.move(to: first)
        points.dropFirst().forEach { path.addLine(to: $0) }
        path.addLine(to: CGPoint(x: last.x, y: size.height))
        path.addLine(to: CGPoint(x: first.x, y: size.height))
        path.closeSubpath()
        return path
    }
}

#Preview {
    HStack(spacing: 10) {
        SparklineView(scores: [81, 79, 78, 77, 75, 74, 72, 71, 70, 68])
        SparklineView(scores: [74])
        SparklineView(scores: [])
    }
    .padding()
    .background(Color(hex: "#0a0a0a"))
}
```

- [ ] **Step 2: Build and check preview**

`Cmd+B`. Confirm: line rises left to right with gradient fill and endpoint dot. Single score and empty states show "—".

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI/Views/Dashboard/SparklineView.swift"
git commit -m "feat: add SparklineView with gradient fill and trend label"
```

---

## Task 6: TasksCardView

**Files:**
- Create: `Ascend AI/Ascend AI/Views/Dashboard/TasksCardView.swift`

- [ ] **Step 1: Create TasksCardView**

Create `Ascend AI/Ascend AI/Views/Dashboard/TasksCardView.swift`:

```swift
import SwiftUI

struct TasksCardView: View {
    let tasks: [AscendTask]
    let onToggle: (AscendTask) async -> Void

    @State private var headerFlash = false

    private var completedCount: Int {
        tasks.filter { $0.completed }.count
    }

    private var allComplete: Bool {
        !tasks.isEmpty && completedCount == tasks.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Daily Tasks")
                    .font(Theme.Typography.bodyMedium())
                    .fontWeight(.semibold)
                    .foregroundColor(Theme.Colors.textPrimary)
                Spacer()
                Text("\(completedCount) / \(tasks.count)")
                    .font(Theme.Typography.caption())
                    .fontWeight(.bold)
                    .foregroundColor(Theme.Colors.accent)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(Theme.Colors.accent.opacity(0.08))
                    .clipShape(Capsule())
                    .overlay(Capsule().strokeBorder(Theme.Colors.accent.opacity(0.17), lineWidth: 1))
            }
            .padding(.bottom, 12)

            if tasks.isEmpty {
                Text("Your routine is being prepared")
                    .font(Theme.Typography.bodySmall())
                    .foregroundColor(Theme.Colors.textSecondary)
                    .padding(.vertical, 8)
            } else {
                ForEach(Array(tasks.enumerated()), id: \.element.id) { index, task in
                    TaskRowView(task: task, onToggle: { await onToggle(task) })
                    if index < tasks.count - 1 {
                        Divider()
                            .background(Color.white.opacity(0.06))
                    }
                }
            }
        }
        .padding(18)
        .background(
            allComplete && headerFlash
                ? Theme.Colors.accent.opacity(0.08)
                : Theme.Colors.surface
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(
                    allComplete && headerFlash
                        ? Theme.Colors.accent.opacity(0.3)
                        : Color.white.opacity(0.06),
                    lineWidth: 1
                )
        )
        .onChange(of: allComplete) { _, complete in
            guard complete else { return }
            withAnimation(.easeInOut(duration: 0.3)) { headerFlash = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                withAnimation(.easeInOut(duration: 0.4)) { headerFlash = false }
            }
        }
    }
}

private struct TaskRowView: View {
    let task: AscendTask
    let onToggle: () async -> Void

    var body: some View {
        HStack(spacing: 12) {
            CheckboxView(isChecked: task.completed)

            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(Theme.Typography.bodySmall())
                    .fontWeight(.medium)
                    .foregroundColor(task.completed ? Theme.Colors.textTertiary : Theme.Colors.textPrimary)
                    .strikethrough(task.completed, color: Theme.Colors.textTertiary)

                Text(task.category.uppercased())
                    .font(Theme.Typography.caption())
                    .foregroundColor(Theme.Colors.textTertiary)
                    .kerning(1)
            }

            Spacer()
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .onTapGesture {
            let generator = UIImpactFeedbackGenerator(style: .medium)
            generator.impactOccurred()
            Task { await onToggle() }
        }
    }
}

private struct CheckboxView: View {
    let isChecked: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7)
                .fill(isChecked ? Theme.Colors.accent : Color.clear)
                .frame(width: 22, height: 22)
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .strokeBorder(isChecked ? Theme.Colors.accent : Color.white.opacity(0.2), lineWidth: 1.5)
                )

            if isChecked {
                Path { path in
                    path.move(to: CGPoint(x: 6, y: 11))
                    path.addLine(to: CGPoint(x: 9.5, y: 14.5))
                    path.addLine(to: CGPoint(x: 16, y: 8))
                }
                .stroke(Color.black, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                .frame(width: 22, height: 22)
            }
        }
    }
}

#Preview {
    let tasks = [
        AscendTask(id: UUID(), userId: UUID(), category: "Skincare", title: "Apply SPF 50 moisturizer", completed: true, date: Date()),
        AscendTask(id: UUID(), userId: UUID(), category: "Skincare", title: "Jade roller — 10 min", completed: false, date: Date()),
        AscendTask(id: UUID(), userId: UUID(), category: "Jawline", title: "Gua sha jaw protocol", completed: false, date: Date())
    ]
    TasksCardView(tasks: tasks, onToggle: { _ in })
        .padding()
        .background(Color(hex: "#0a0a0a"))
}
```

- [ ] **Step 2: Build and check preview**

`Cmd+B`. Confirm: first task shows strikethrough, completion pill reads "1 / 3", empty state shows message when tasks array is empty.

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI/Views/Dashboard/TasksCardView.swift"
git commit -m "feat: add TasksCardView with dynamic task rows and haptic toggle"
```

---

## Task 7: NextAnalysisCardView

**Files:**
- Create: `Ascend AI/Ascend AI/Views/Dashboard/NextAnalysisCardView.swift`

- [ ] **Step 1: Create NextAnalysisCardView**

Create `Ascend AI/Ascend AI/Views/Dashboard/NextAnalysisCardView.swift`:

```swift
import SwiftUI

struct NextAnalysisCardView: View {
    let daysSinceLastAnalysis: Int?
    let onTap: () -> Void

    private var daysRemaining: Int {
        let days = daysSinceLastAnalysis ?? 0
        return max(0, 7 - days)
    }

    private var isUnlocked: Bool {
        guard let days = daysSinceLastAnalysis else { return false }
        return days >= 7
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("NEXT ANALYSIS")
                .font(Theme.Typography.caption())
                .foregroundColor(Color(hex: "#6a5520"))
                .kerning(1.5)
                .padding(.bottom, 4)

            Text("Rescan face")
                .font(Theme.Typography.bodySmall())
                .fontWeight(.bold)
                .foregroundColor(Theme.Colors.accent)

            Text("Track your changes")
                .font(Theme.Typography.caption())
                .foregroundColor(Color(hex: "#5a4a18"))
                .padding(.bottom, 10)

            Spacer()

            Text(isUnlocked ? "READY" : "\(daysRemaining) DAYS")
                .font(Theme.Typography.caption())
                .fontWeight(.heavy)
                .foregroundColor(.black)
                .kerning(1)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Theme.Colors.accent)
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            LinearGradient(
                colors: [Color(hex: "#1a1600"), Color(hex: "#110e00")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Theme.Colors.accent.opacity(0.25), lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            guard isUnlocked else { return }
            onTap()
        }
        .opacity(isUnlocked ? 1.0 : 0.85)
    }
}

#Preview {
    HStack(spacing: 10) {
        NextAnalysisCardView(daysSinceLastAnalysis: 2, onTap: {})
        NextAnalysisCardView(daysSinceLastAnalysis: 7, onTap: {})
        NextAnalysisCardView(daysSinceLastAnalysis: nil, onTap: {})
    }
    .frame(height: 130)
    .padding()
    .background(Color(hex: "#0a0a0a"))
}
```

- [ ] **Step 2: Build and check preview**

`Cmd+B`. Confirm: locked card shows "5 DAYS", unlocked shows "READY", nil shows "7 DAYS".

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI/Views/Dashboard/NextAnalysisCardView.swift"
git commit -m "feat: add NextAnalysisCardView with countdown and unlock logic"
```

---

## Task 8: DashboardView — assemble

**Files:**
- Modify: `Ascend AI/Ascend AI/Views/Dashboard/DashboardView.swift`

- [ ] **Step 1: Rewrite DashboardView**

Replace the entire contents of `Ascend AI/Ascend AI/Views/Dashboard/DashboardView.swift`:

```swift
import SwiftUI

struct DashboardView: View {
    @Environment(DashboardViewModel.self) private var viewModel
    @AppStorage("onboardingComplete") private var onboardingComplete = false
    @State private var displayedScore: Int = 0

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
                        shimmerPlaceholder
                    } else {
                        cardFeed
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
        .onChange(of: viewModel.currentScore) { _, newScore in
            animateScore(to: newScore)
        }
    }

    private var header: some View {
        HStack {
            Text("Ascend.")
                .font(Theme.Typography.headingLarge())
                .fontWeight(.heavy)
                .foregroundColor(Theme.Colors.textPrimary)
            Spacer()
            Text(Date(), format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                .font(Theme.Typography.caption())
                .foregroundColor(Theme.Colors.textTertiary)
        }
    }

    private var cardFeed: some View {
        VStack(spacing: 10) {
            sectionLabel("Score")
            ScoreCardView(
                score: displayedScore,
                delta: viewModel.scoreDelta,
                avgScore: 61
            )

            sectionLabel("Streak")
            StreakCardView(
                streak: viewModel.streak,
                dotStates: viewModel.weekDotStates
            )

            sectionLabel("Today's Routine")
            TasksCardView(
                tasks: viewModel.tasks,
                onToggle: { task in await viewModel.toggleTask(task) }
            )

            HStack(spacing: 10) {
                SparklineView(scores: viewModel.scoreHistory.map { $0.score })
                NextAnalysisCardView(
                    daysSinceLastAnalysis: viewModel.daysSinceLastAnalysis,
                    onTap: {}
                )
            }
            .frame(height: 130)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    private var shimmerPlaceholder: some View {
        VStack(spacing: 10) {
            ForEach(0..<4, id: \.self) { _ in
                RoundedRectangle(cornerRadius: Theme.Radius.card)
                    .fill(Theme.Colors.surface)
                    .frame(height: 90)
                    .overlay(ShimmerOverlay())
            }
        }
        .padding(.horizontal, 16)
    }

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
        .padding(.top, 8)
        .padding(.bottom, 7)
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

    private func animateScore(to target: Int) {
        if viewModel.hasSeenDashboard {
            displayedScore = target
            return
        }
        displayedScore = 0
        withAnimation(.spring(duration: 0.6)) {
            displayedScore = target
        }
        viewModel.markDashboardSeen()
    }
}

#Preview {
    let vm = DashboardViewModel()
    vm.scoreHistory = [
        Analysis(id: UUID(), userId: UUID(), score: 74,
                 feedback: AnalysisFeedback(strengths: [], improvements: [], summary: ""),
                 imageUrl: "", createdAt: Date()),
        Analysis(id: UUID(), userId: UUID(), score: 71,
                 feedback: AnalysisFeedback(strengths: [], improvements: [], summary: ""),
                 imageUrl: "", createdAt: Calendar.current.date(byAdding: .day, value: -7, to: Date())!)
    ]
    vm.streak = 12
    vm.tasks = [
        AscendTask(id: UUID(), userId: UUID(), category: "Skincare", title: "Apply SPF 50 moisturizer", completed: true, date: Date()),
        AscendTask(id: UUID(), userId: UUID(), category: "Skincare", title: "Jade roller — 10 min", completed: false, date: Date()),
        AscendTask(id: UUID(), userId: UUID(), category: "Jawline", title: "Gua sha jaw protocol", completed: false, date: Date())
    ]
    let dotStates: [DashboardViewModel.DotState] = [.complete, .complete, .missed, .complete, .complete, .complete, .today]
    vm.weekTaskHistory = []
    return DashboardView()
        .environment(vm)
}
```

- [ ] **Step 2: Build and check preview**

`Cmd+B`, open preview canvas. Confirm: all four card sections render, shimmer appears during loading, score shows correctly.

- [ ] **Step 3: Commit**

```bash
git add "Ascend AI/Ascend AI/Views/Dashboard/DashboardView.swift"
git commit -m "feat: implement DashboardView assembling all card components"
```

---

## Task 9: ContentView — TabView + stub screens

**Files:**
- Modify: `Ascend AI/Ascend AI/ContentView.swift`
- Create: `Ascend AI/Ascend AI/Views/Progress/ProgressScreenView.swift`
- Create: `Ascend AI/Ascend AI/Views/Settings/SettingsView.swift`

- [ ] **Step 1: Create stub ProgressScreenView**

Create `Ascend AI/Ascend AI/Views/Progress/ProgressScreenView.swift`:

```swift
import SwiftUI

struct ProgressScreenView: View {
    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            Text("Progress")
                .font(Theme.Typography.headingLarge())
                .foregroundColor(Theme.Colors.textPrimary)
        }
    }
}
```

- [ ] **Step 2: Create stub SettingsView**

Create `Ascend AI/Ascend AI/Views/Settings/SettingsView.swift`:

```swift
import SwiftUI

struct SettingsView: View {
    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            Text("Settings")
                .font(Theme.Typography.headingLarge())
                .foregroundColor(Theme.Colors.textPrimary)
        }
    }
}
```

- [ ] **Step 3: Rewrite ContentView with TabView**

Replace the entire contents of `Ascend AI/Ascend AI/ContentView.swift`:

```swift
import SwiftUI

struct ContentView: View {
    @AppStorage("onboardingComplete") private var onboardingComplete = false
    @State private var viewModel = DashboardViewModel()

    var body: some View {
        if onboardingComplete {
            TabView {
                DashboardView()
                    .tabItem {
                        Label("Home", systemImage: "house")
                    }
                ProgressScreenView()
                    .tabItem {
                        Label("Progress", systemImage: "chart.line.uptrend.xyaxis")
                    }
                SettingsView()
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

- [ ] **Step 4: Build and run on iPhone 15 Pro simulator**

`Cmd+R`. Select iPhone 15 Pro simulator. Confirm:
- Onboarding shows when `onboardingComplete` is false (default)
- In DEBUG, tap "Reset Onboarding" on the old dashboard to test — note: after this task, that debug button is gone. Instead, manually set `@AppStorage("onboardingComplete") = true` in a debug scheme environment variable, or temporarily hardcode `onboardingComplete = true` in `ContentView` to test the tab bar
- Tab bar shows Home / Progress / Settings tabs in gold/grey
- Switching tabs works

- [ ] **Step 5: Commit**

```bash
git add "Ascend AI/Ascend AI/ContentView.swift" \
        "Ascend AI/Ascend AI/Views/Progress/ProgressScreenView.swift" \
        "Ascend AI/Ascend AI/Views/Settings/SettingsView.swift"
git commit -m "feat: wrap app in TabView with Home, Progress, Settings tabs"
```

---

## Manual Test Checklist

Run through these on the iPhone 15 Pro simulator after all tasks are complete:

- [ ] Tab bar shows three tabs; active tab glows gold
- [ ] Switching to Progress and Settings shows stub screens
- [ ] Score card renders with number, delta, progress bar, avg label
- [ ] Streak card shows count and 7 dots
- [ ] Tasks card shows all tasks (0, 1, and 3 task scenarios)
- [ ] Tapping a task row toggles checkbox with haptic feedback
- [ ] Completed tasks show strikethrough
- [ ] Completion pill updates when tasks are toggled
- [ ] Sparkline card renders trend line and label
- [ ] Next Analysis card shows correct countdown
- [ ] Pull to refresh triggers re-fetch
- [ ] Shimmer state shows during initial load
- [ ] Error banner appears and is non-blocking when network is off
