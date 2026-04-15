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

    func rescheduleIfNeeded() async {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized else { return }
        let pending = await center.pendingNotificationRequests()
        let ids = Set(pending.map { $0.identifier })
        if morningEnabled && !ids.contains("ascend.morning") { scheduleDailyReminder() }
        if eveningEnabled && !ids.contains("ascend.evening") { scheduleEveningNudge() }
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
    }
}
