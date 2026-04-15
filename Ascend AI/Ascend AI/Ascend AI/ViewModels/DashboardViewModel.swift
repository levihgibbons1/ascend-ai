import Foundation
import Supabase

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

    var avgScore: Int {
        guard !scoreHistory.isEmpty else { return 0 }
        return scoreHistory.map { $0.score }.reduce(0, +) / scoreHistory.count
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
        isLoading = true
        error = nil
        guard let userId = SupabaseService.shared.client.auth.currentSession?.user.id else {
            error = "Not signed in"
            isLoading = false
            return
        }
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
            if let latest = scoreHistory.first {
                NotificationService.shared.scheduleRescanReminder(from: latest.createdAt)
            }
            tasks = fetchedTasks
            streak = fetchedUser.streak
            Task { await NotificationService.shared.scheduleStreakMilestone(streak: streak) }
            weekTaskHistory = fetchedWeekTasks
        } catch {
            self.error = "Couldn't load your data. Pull to refresh."
        }
        isLoading = false
    }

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

    func markDashboardSeen() {
        UserDefaults.standard.set(true, forKey: "hasSeenDashboard")
        hasSeenDashboard = true
    }
}
