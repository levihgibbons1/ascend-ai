import Foundation
import Supabase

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
    var weekOffset: Int = 0
    var selectedSlot: RoutineSlot = .morning
    var selectedDay: Date? = nil
    var isLoading: Bool = false
    var error: String? = nil

    enum RoutineSlot: Equatable {
        case morning, night
    }

    func defaultSlot(for date: Date = Date()) -> RoutineSlot {
        let hour = Calendar.current.component(.hour, from: date)
        return hour < 17 ? .morning : .night
    }

    var filteredTasks: [AscendTask] {
        let slotString = selectedSlot == .morning ? "morning" : "night"
        return todayTasks.filter { $0.slot == slotString }
    }

    var filteredTasksCompletedCount: Int {
        filteredTasks.filter { $0.completed }.count
    }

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
        // Find the Monday on or before today, then shift by weekOffset weeks
        let todayWeekday = calendar.component(.weekday, from: today) // 1=Sun..7=Sat
        let daysSinceMonday = (todayWeekday + 5) % 7               // 0=Mon..6=Sun
        let thisMonday = calendar.date(byAdding: .day, value: -daysSinceMonday, to: today) ?? today
        let weekStart = calendar.date(byAdding: .weekOfYear, value: weekOffset, to: thisMonday) ?? thisMonday

        let initials = ["M", "T", "W", "T", "F", "S", "S"]
        return (0..<7).map { index in
            let day = calendar.date(byAdding: .day, value: index, to: weekStart) ?? weekStart
            let dayTasks = allTimeTasks.filter { calendar.isDate($0.date, inSameDayAs: day) }
            let completed = dayTasks.filter { $0.completed }.count
            let total = dayTasks.count
            let state: DayState
            if calendar.isDate(day, inSameDayAs: today) {
                state = .today
            } else if day > today {
                state = .empty
            } else if total == 0 {
                state = .empty
            } else if completed == total {
                state = .full
            } else {
                state = .partial
            }
            return WeekDay(id: index, date: day, initial: initials[index],
                           state: state, completedCount: completed, totalCount: total)
        }
    }

    var weekDayStates: [DayState] {
        weekDays.map { $0.state }
    }

    func tasks(for day: Date) -> [AscendTask] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return allTimeTasks.filter { calendar.isDate($0.date, inSameDayAs: day) }
    }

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

    struct HeatmapDay: Identifiable {
        let id: String
        let date: Date
        let level: Int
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
