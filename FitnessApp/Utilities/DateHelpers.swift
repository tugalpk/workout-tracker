import Foundation
import SwiftData

/// Takvim şeridi ve filtreleme için tarih yardımcıları.
/// Hafta her zaman Pazartesi başlar, cihaz bölgesinden bağımsız.
/// Tarih metinleri uygulamada seçili dile (Türkçe / İngilizce) göre yazılır.
enum DateHelpers {

    /// Haftanın günleri için kısa etiketler (Pazartesi → Pazar).
    static var weekdaySymbols: [String] {
        ThemeSettings.shared.language == .en
            ? ["M", "T", "W", "T", "F", "S", "S"]
            : ["P", "S", "Ç", "P", "C", "C", "P"]
    }

    /// Uygulamada seçili dilin bölge ayarı.
    static var locale: Locale { ThemeSettings.shared.language.locale }

    /// `Calendar.weekday` değerinde Pazartesi = 2.
    private static let mondayWeekday = 2

    /// Saat dilimi değişikliklerini yakalamak için her çağrıda güncel takvim.
    static var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = .current
        cal.firstWeekday = mondayWeekday
        return cal
    }

    // MARK: - Normalizasyon

    static func startOfDay(_ date: Date) -> Date {
        calendar.startOfDay(for: date)
    }

    /// Yaz saati geçişlerinde güvenli gün ekleme.
    static func addingDays(_ days: Int, to date: Date) -> Date {
        calendar.date(byAdding: .day, value: days, to: date)
            ?? date.addingTimeInterval(Double(days) * 86_400)
    }

    // MARK: - Hafta hesapları

    /// Verilen tarihin içinde bulunduğu haftanın Pazartesi 00:00'ı.
    static func startOfWeek(for date: Date) -> Date {
        let day = startOfDay(date)
        let weekday = calendar.component(.weekday, from: day) // 1 = Pazar … 7 = Cumartesi
        let offset = (weekday - mondayWeekday + 7) % 7
        return addingDays(-offset, to: day)
    }

    /// Pazartesi'den Pazar'a 7 gün.
    static func daysOfWeek(startingAt weekStart: Date) -> [Date] {
        (0..<7).map { addingDays($0, to: weekStart) }
    }

    static func daysOfWeek(containing date: Date) -> [Date] {
        daysOfWeek(startingAt: startOfWeek(for: date))
    }

    /// Hafta kaydırınca seçilecek gün: bu haftaya gelince bugün,
    /// geri gidince haftanın son günü (Pazar), ileri gidince ilk günü (Pazartesi).
    static func shiftWeek(_ date: Date, by weeks: Int) -> Date {
        let target = addingDays(weeks * 7, to: startOfWeek(for: date))
        if isSameDay(target, startOfWeek(for: .now)) { return startOfDay(.now) }
        return weeks < 0 ? addingDays(6, to: target) : target
    }

    /// 0 = Pazartesi … 6 = Pazar
    static func weekdayIndex(of date: Date) -> Int {
        let weekday = calendar.component(.weekday, from: date)
        return (weekday - mondayWeekday + 7) % 7
    }

    // MARK: - Karşılaştırma

    static func isSameDay(_ lhs: Date, _ rhs: Date) -> Bool {
        calendar.isDate(lhs, inSameDayAs: rhs)
    }

    static func isToday(_ date: Date) -> Bool {
        isSameDay(date, .now)
    }

    /// Bugünden geriye kaç gün önce (bugün = 0).
    static func daysAgo(_ date: Date) -> Int {
        calendar.dateComponents([.day], from: startOfDay(date), to: startOfDay(.now)).day ?? 0
    }

    /// "Bugün", "Dün", "5 gün önce" / "Today", "Yesterday", "5 days ago"
    static func daysAgoText(_ date: Date) -> String {
        switch daysAgo(date) {
        case ..<0: return L("İleri tarih", "Upcoming")
        case 0: return L("Bugün", "Today")
        case 1: return L("Dün", "Yesterday")
        case let days: return L("\(days) gün önce", "\(days) days ago")
        }
    }

    /// Gün sonrası mı? (bugünden ileri bir gün)
    static func isFuture(_ date: Date) -> Bool {
        startOfDay(date) > startOfDay(.now)
    }

    static func dayNumber(_ date: Date) -> Int {
        calendar.component(.day, from: date)
    }

    // MARK: - Filtreleme

    /// Haftalık sorgu sonucundan seçili güne ait antrenmanı bulur.
    static func workout(on date: Date, in workouts: [WorkoutDay]) -> WorkoutDay? {
        workouts.first { isSameDay($0.date, date) }
    }

    /// Takvim şeridinde işaret (nokta) gösterilecek günler.
    static func markedDays(in workouts: [WorkoutDay]) -> Set<Date> {
        Set(workouts.map { startOfDay($0.date) })
    }

    // MARK: - Metinler

    /// TR: "14 – 20 Ara 2026", "29 Ara – 4 Oca 2027"
    /// EN: "Dec 14 – 20, 2026", "Dec 29 – Jan 4, 2027"
    static func weekTitle(for weekStart: Date) -> String {
        let end = addingDays(6, to: weekStart)
        let sameMonth = calendar.isDate(weekStart, equalTo: end, toGranularity: .month)
        let sameYear = calendar.isDate(weekStart, equalTo: end, toGranularity: .year)
        let loc = locale

        func month(_ date: Date) -> String { date.formatted(.dateTime.month(.abbreviated).locale(loc)) }
        func day(_ date: Date) -> String { "\(dayNumber(date))" }
        func year(_ date: Date) -> String { "\(calendar.component(.year, from: date))" }

        if ThemeSettings.shared.language == .en {
            if sameMonth {
                return "\(month(weekStart)) \(day(weekStart)) – \(day(end)), \(year(end))"
            }
            let startYear = sameYear ? "" : ", \(year(weekStart))"
            return "\(month(weekStart)) \(day(weekStart))\(startYear) – \(month(end)) \(day(end)), \(year(end))"
        } else {
            if sameMonth {
                return "\(day(weekStart)) – \(day(end)) \(month(end)) \(year(end))"
            }
            let startYear = sameYear ? "" : " \(year(weekStart))"
            return "\(day(weekStart)) \(month(weekStart))\(startYear) – \(day(end)) \(month(end)) \(year(end))"
        }
    }

    /// Kısa tarih: "14 Ara" / "Dec 14" (isteğe bağlı yıl ile).
    static func shortDate(_ date: Date, withYear: Bool = false) -> String {
        let style = withYear
            ? Date.FormatStyle.dateTime.day().month(.abbreviated).year()
            : Date.FormatStyle.dateTime.day().month(.abbreviated)
        return date.formatted(style.locale(locale))
    }

    /// "Bu hafta", "Geçen hafta", "3 hafta önce" …
    static func relativeWeekLabel(for weekStart: Date) -> String {
        let current = startOfWeek(for: .now)
        let dayDiff = calendar.dateComponents([.day], from: current, to: weekStart).day ?? 0
        let weeks = Int((Double(dayDiff) / 7).rounded())
        switch weeks {
        case 0: return L("Bu hafta", "This week")
        case -1: return L("Geçen hafta", "Last week")
        case 1: return L("Gelecek hafta", "Next week")
        case let value where value < 0: return L("\(-value) hafta önce", "\(-value) weeks ago")
        default: return L("\(weeks) hafta sonra", "In \(weeks) weeks")
        }
    }

    /// Örn. "16 Aralık Çarşamba" / "Wednesday, December 16"
    static func longDayTitle(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(locale))
    }
}
