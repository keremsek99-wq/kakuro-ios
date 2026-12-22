import Foundation
import UserNotifications

/// One evening nudge for the daily special, only for players who asked for it.
/// Seven single notifications are kept ahead instead of one repeating one, so a day whose
/// special is already done gets none.
@MainActor
enum Reminders {
    nonisolated static let hour = 19
    nonisolated static let daysAhead = 7
    private static let prefix = "daily-special-"

    /// Shows the iOS prompt the first time; later calls return the stored answer.
    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        default:
            return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        }
    }

    static func reschedule(on: Bool, todayDone: Bool, streak: Int) {
        guard !Ads.screenshotMode, !Ads.runningTests else { return }
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: (0...daysAhead).map { prefix + "\($0)" })
        guard on else { return }
        let calendar = Calendar.current
        for (index, date) in fireDates(todayDone: todayDone, now: Date(), calendar: calendar).enumerated() {
            let content = UNMutableNotificationContent()
            content.title = String(localized: "Today's special is ready")
            // The streak is only sure for the first nudge; a skipped day breaks it.
            content.body = index == 0 && streak > 0
                ? String(localized: "Otto saved you a seat. Keep your \(streak) day streak going.")
                : String(localized: "Otto saved you a seat at the counter.")
            content.sound = .default
            let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            center.add(UNNotificationRequest(identifier: prefix + "\(index)", content: content, trigger: trigger))
        }
    }

    /// The next evenings to nudge on: today only if it is still ahead and the special is not done.
    nonisolated static func fireDates(todayDone: Bool, now: Date, calendar: Calendar) -> [Date] {
        let today = calendar.startOfDay(for: now)
        var out: [Date] = []
        for offset in 0...daysAhead {
            guard out.count < daysAhead,
                  let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let fire = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) else { continue }
            guard fire > now else { continue }
            // 19:00 is local, but the daily board rolls over at UTC midnight.
            if todayDone && PackStore.dayString(fire) == PackStore.dayString(now) { continue }
            out.append(fire)
        }
        return out
    }
}
