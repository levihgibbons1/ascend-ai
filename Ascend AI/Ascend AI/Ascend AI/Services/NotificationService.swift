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
            if newValue {
                scheduleDailyReminder()
            } else {
                center.removePendingNotificationRequests(withIdentifiers: ["ascend.morning"])
            }
        }
    }

    var eveningEnabled: Bool {
        get { UserDefaults.standard.object(forKey: "ascend.eveningEnabled") as? Bool ?? true }
        set {
            UserDefaults.standard.set(newValue, forKey: "ascend.eveningEnabled")
            if newValue {
                scheduleEveningNudge()
            } else {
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
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: fireDate.timeIntervalSinceNow, repeats: false)
        center.add(UNNotificationRequest(identifier: "ascend.rescan", content: content, trigger: trigger))
    }

    // MARK: - Engagement

    func scheduleStreakMilestone(streak: Int) async {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized else { return }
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
        try? await center.add(UNNotificationRequest(identifier: key, content: content, trigger: trigger))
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
        try? await center.add(UNNotificationRequest(identifier: "ascend.alldone", content: content, trigger: trigger))
        UserDefaults.standard.set(Date(), forKey: key)
    }

    func scheduleComebackNudge() {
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

    func rescheduleIfNeeded() async {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized else { return }
        let pending = await center.pendingNotificationRequests()
        let ids = Set(pending.map { $0.identifier })
        if morningEnabled && !ids.contains("ascend.morning") { scheduleDailyReminder() }
        if eveningEnabled && !ids.contains("ascend.evening") { scheduleEveningNudge() }
        if !ids.contains("ascend.weekly") { scheduleWeeklySummary() }
    }

    // MARK: - Cancellation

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
        for milestone in [7, 14, 30] {
            UserDefaults.standard.removeObject(forKey: "ascend.milestone.\(milestone)")
        }
    }
}
