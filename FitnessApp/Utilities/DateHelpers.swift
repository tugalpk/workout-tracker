import Foundation
import SwiftData

/// Takvim şeridi ve filtreleme için tarih yardımcıları.
/// Hafta her zaman Pazartesi başlar (M T W T F S S), cihaz bölgesinden bağımsız.
enum DateHelpers {

    /// Haftanın günleri için kısa etiketler (Pazartesi → Pazar).
    static let weekdaySymbols = ["M", "T", "W", "T", "F", "S", "S"]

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

    /// Haftanın aynı gününü koruyarak ileri/geri hafta kaydırır.
    static func shiftWeek(_ date: Date, by weeks: Int) -> Date {
        addingDays(weeks * 7, to: startOfDay(date))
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

    /// Örn. "14 – 20 Ara 2026" veya "29 Ara – 4 Oca 2027"
    static func weekTitle(for weekStart: Date) -> String {
        let end = addingDays(6, to: weekStart)
        let sameMonth = calendar.isDate(weekStart, equalTo: end, toGranularity: .month)
        let startText = sameMonth
            ? weekStart.formatted(.dateTime.day())
            : weekStart.formatted(.dateTime.day().month(.abbreviated))
        let endText = end.formatted(.dateTime.day().month(.abbreviated).year())
        return "\(startText) – \(endText)"
    }

    /// "Bu hafta", "Geçen hafta", "3 hafta önce" …
    static func relativeWeekLabel(for weekStart: Date) -> String {
        let current = startOfWeek(for: .now)
        let dayDiff = calendar.dateComponents([.day], from: current, to: weekStart).day ?? 0
        let weeks = Int((Double(dayDiff) / 7).rounded())
        switch weeks {
        case 0: return "Bu hafta"
        case -1: return "Geçen hafta"
        case 1: return "Gelecek hafta"
        case let value where value < 0: return "\(-value) hafta önce"
        default: return "\(weeks) hafta sonra"
        }
    }

    /// Örn. "Çarşamba, 16 Aralık"
    static func longDayTitle(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }
}
