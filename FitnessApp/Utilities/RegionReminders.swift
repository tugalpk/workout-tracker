import Foundation
import SwiftData
import UserNotifications

/// "Uzun süredir çalışmadığın bölge" hatırlatmaları.
///
/// Ayarlar UserDefaults'ta tutulur. Bildirim açıksa, bir bölge eşik gününe ulaştığı ilk
/// akşam (18:00) tek bir yerel bildirim planlanır. Uygulama her arka plana geçtiğinde
/// plan güncel verilere göre yeniden kurulur; o bölgeyi çalışırsan bildirim iptal olur.
enum RegionReminders {

    static let enabledKey = "reminders.enabled"
    static let thresholdKey = "reminders.thresholdDays"
    static let bannerDismissedKey = "reminders.bannerDismissedDay"
    static let defaultThreshold = 7

    private static let notificationID = "region-reminder"
    private static let reminderHour = 18

    static var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: enabledKey)
    }

    static var thresholdDays: Int {
        let value = UserDefaults.standard.integer(forKey: thresholdKey)
        return value > 0 ? value : defaultThreshold
    }

    /// Bildirim izni ister. İzin verilmezse false döner.
    static func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [notificationID])
    }

    /// Güncel verilere göre bir sonraki hatırlatmayı planlar.
    static func reschedule(in context: ModelContext) {
        cancel()
        guard isEnabled else { return }

        let groups = (try? context.fetch(FetchDescriptor<MuscleGroup>())) ?? []
        let threshold = thresholdDays
        let worked = MuscleOperations.statuses(for: groups).filter { $0.lastDate != nil }
        guard !worked.isEmpty else { return }

        // Her bölgenin eşiğe ulaştığı akşam; geçmişte kaldıysa bir sonraki 18:00.
        let nextSlot = nextReminderSlot(after: .now)
        let dueDates: [(status: RegionStatus, date: Date)] = worked.compactMap { status in
            guard let last = status.lastDate else { return nil }
            let dueDay = DateHelpers.addingDays(threshold, to: DateHelpers.startOfDay(last))
            let due = DateHelpers.calendar.date(bySettingHour: reminderHour, minute: 0, second: 0, of: dueDay) ?? dueDay
            return (status, max(due, nextSlot))
        }
        guard let fireDate = dueDates.map(\.date).min() else { return }

        let regions = dueDates
            .filter { DateHelpers.isSameDay($0.date, fireDate) }
            .map(\.status)
        guard !regions.isEmpty else { return }

        let content = UNMutableNotificationContent()
        content.title = "Logger Room"
        content.body = message(for: regions, on: fireDate)
        content.sound = .default

        let components = DateHelpers.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: notificationID, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    private static func nextReminderSlot(after date: Date) -> Date {
        let cal = DateHelpers.calendar
        let todaySlot = cal.date(bySettingHour: reminderHour, minute: 0, second: 0, of: date) ?? date
        return todaySlot > date ? todaySlot : DateHelpers.addingDays(1, to: todaySlot)
    }

    private static func message(for regions: [RegionStatus], on fireDate: Date) -> String {
        func days(_ status: RegionStatus) -> Int {
            guard let last = status.lastDate else { return 0 }
            return DateHelpers.calendar.dateComponents(
                [.day],
                from: DateHelpers.startOfDay(last),
                to: DateHelpers.startOfDay(fireDate)
            ).day ?? 0
        }
        if regions.count == 1, let region = regions.first {
            return L(
                "\(region.group.displayName) bölgesini \(days(region)) gündür çalışmadın.",
                "You haven't trained \(region.group.displayName) for \(days(region)) days."
            )
        }
        let names = regions.prefix(3).map(\.group.displayName).joined(separator: ", ")
        let extraCount = regions.count - 3
        let extra = extraCount > 0 ? L(" ve \(extraCount) bölge daha", " and \(extraCount) more") : ""
        return L(
            "\(names)\(extra) en az \(thresholdDays) gündür çalışılmadı.",
            "\(names)\(extra) haven't been trained for \(thresholdDays)+ days."
        )
    }
}
