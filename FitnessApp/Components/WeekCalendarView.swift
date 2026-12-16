import SwiftUI

/// Üst alandaki haftalık takvim şeridi.
/// - Ok butonları veya yatay kaydırma ile önceki/sonraki haftaya geçilir.
/// - Seçili gün beyaz dolgu, bugün accent çerçeve, antrenmanlı günler accent nokta ile işaretlenir.
struct WeekCalendarView: View {
    let weekStart: Date
    @Binding var selectedDate: Date
    let markedDays: Set<Date>

    @State private var slideEdge: Edge = .trailing

    private var days: [Date] { DateHelpers.daysOfWeek(startingAt: weekStart) }

    var body: some View {
        VStack(spacing: 14) {
            header

            HStack(spacing: 0) {
                ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            selectedDate = day
                        }
                    } label: {
                        DayCircleView(
                            symbol: DateHelpers.weekdaySymbols[index],
                            dayNumber: DateHelpers.dayNumber(day),
                            isSelected: DateHelpers.isSameDay(day, selectedDate),
                            isToday: DateHelpers.isToday(day),
                            hasWorkout: markedDays.contains(DateHelpers.startOfDay(day))
                        )
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel(accessibilityText(for: day))
                }
            }
            .id(weekStart)
            .transition(.push(from: slideEdge))
        }
        .padding(.top, 8)
        .clipped()
        .contentShape(Rectangle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 24)
                .onEnded { value in
                    let horizontal = value.translation.width
                    guard abs(horizontal) > abs(value.translation.height), abs(horizontal) > 50 else { return }
                    shiftWeek(by: horizontal < 0 ? 1 : -1)
                }
        )
    }

    private var header: some View {
        HStack {
            arrowButton(systemName: "chevron.left", label: "Önceki hafta") { shiftWeek(by: -1) }

            Spacer()

            VStack(spacing: 2) {
                Text(DateHelpers.weekTitle(for: weekStart))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(DateHelpers.relativeWeekLabel(for: weekStart))
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            .contentTransition(.numericText())

            Spacer()

            arrowButton(systemName: "chevron.right", label: "Sonraki hafta") { shiftWeek(by: 1) }
        }
    }

    private func arrowButton(systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Theme.card))
                .overlay(Circle().strokeBorder(Theme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func shiftWeek(by weeks: Int) {
        slideEdge = weeks > 0 ? .trailing : .leading
        withAnimation(.snappy(duration: 0.3)) {
            selectedDate = DateHelpers.shiftWeek(selectedDate, by: weeks)
        }
    }

    private func accessibilityText(for day: Date) -> String {
        let base = day.formatted(.dateTime.weekday(.wide).day().month(.wide))
        return markedDays.contains(DateHelpers.startOfDay(day)) ? "\(base), antrenman var" : base
    }
}

/// Tek bir gün dairesi.
struct DayCircleView: View {
    let symbol: String
    let dayNumber: Int
    let isSelected: Bool
    let isToday: Bool
    let hasWorkout: Bool

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle().fill(fillColor)
                Circle().strokeBorder(strokeColor, lineWidth: isToday && !isSelected ? 1.5 : 1)
                Text(symbol)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(textColor)
            }
            .frame(width: 40, height: 40)

            Text("\(dayNumber)")
                .font(.caption2.weight(.medium).monospacedDigit())
                .foregroundStyle(isSelected ? Theme.textPrimary : Theme.textSecondary)

            Circle()
                .fill(hasWorkout ? Theme.accent : Color.clear)
                .frame(width: 5, height: 5)
        }
        .contentShape(Rectangle())
    }

    private var fillColor: Color {
        if isSelected { return Theme.textPrimary }
        if hasWorkout { return Theme.accent.opacity(0.16) }
        return Theme.card
    }

    private var strokeColor: Color {
        if isSelected { return Theme.textPrimary }
        if isToday { return Theme.accent }
        if hasWorkout { return Theme.accent.opacity(0.45) }
        return Theme.border
    }

    private var textColor: Color {
        if isSelected { return Theme.background }
        if hasWorkout { return Theme.accent }
        return Theme.textPrimary
    }
}
