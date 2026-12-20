import Foundation
import UserNotifications

/// Local notifications at 9:00 on the days Engine.reminders returns. They are scheduled on the device
/// by iOS itself; no server is involved.
@MainActor
enum Reminders {
    static let prefix = "pratica."
    static let limit = 60          // iOS keeps at most 64 pending notifications per app

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func reschedule(_ store: AppStore) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: pending)
        guard store.remindersOn, store.todayOverride == nil else { return }

        let list = Engine.reminders(store.content, store.profile, done: store.done, today: store.today)
        for r in list.prefix(limit) {
            guard let step = store.content.step(r.stepID), let due = store.deadline(step) else { continue }
            let content = UNMutableNotificationContent()
            content.title = step.title
            content.body = message(daysBefore: r.daysBefore, due: due)
            content.sound = .default
            let c = r.day.components
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: DateComponents(year: c.year, month: c.month, day: c.day, hour: 9, minute: 0),
                repeats: false)
            let id = "\(prefix)\(r.stepID).\(r.daysBefore)"
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
    }

    static func message(daysBefore: Int, due: Day) -> String {
        let date = due.date().formatted(.dateTime.weekday(.wide).day().month(.wide))
        switch daysBefore {
        case 0: return "Due today, \(date)."
        case 1: return "Due tomorrow, \(date)."
        default: return "Due in \(daysBefore) days, on \(date)."
        }
    }
}
