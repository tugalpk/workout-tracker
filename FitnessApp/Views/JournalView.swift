import SwiftUI
import SwiftData
import Charts

/// Journal sekmesi: seçili güne ait serbest not ve vücut ağırlığı.
/// İkisi de isteğe bağlıdır ve birbirinden bağımsız kaydedilir.
struct JournalView: View {
    @Binding var selectedDate: Date

    var body: some View {
        NavigationStack {
            WeekCalendarScaffold(
                selectedDate: $selectedDate,
                title: L("Günlük", "Journal"),
                isMarked: { $0.hasJournal }
            ) { weekDays in
                JournalDayEditor(
                    date: selectedDate,
                    day: DateHelpers.workout(on: selectedDate, in: weekDays)
                )
                .id(DateHelpers.startOfDay(selectedDate))
            }
        }
    }
}

/// Tek bir günün not + kilo düzenleyicisi. Yazdıkça otomatik kaydeder.
private struct JournalDayEditor: View {
    @Environment(\.modelContext) private var modelContext

    let date: Date
    let day: WorkoutDay?

    @Query(sort: \WorkoutDay.date) private var allDays: [WorkoutDay]

    @State private var noteText: String
    @State private var weightText: String
    @FocusState private var focusedField: FormField?

    init(date: Date, day: WorkoutDay?) {
        self.date = date
        self.day = day
        _noteText = State(initialValue: day?.journalNote ?? "")
        _weightText = State(initialValue: day?.bodyWeight.map { WeightFormat.string($0) } ?? "")
    }

    // MARK: - Kilo

    private enum WeightInput {
        case empty
        case valid(Double)
        case invalid
    }

    private var weightInput: WeightInput {
        let text = weightText.trimmed
        guard !text.isEmpty else { return .empty }
        guard let value = NumberParsing.weight(from: text), value >= 20, value <= 400 else { return .invalid }
        return .valid(value)
    }

    private var weightEntries: [(date: Date, weight: Double)] {
        allDays.compactMap { day in
            guard let weight = day.bodyWeight else { return nil }
            return (day.date, weight)
        }
    }

    /// Bu günden önce girilmiş son kilo.
    private var previousWeight: (date: Date, weight: Double)? {
        let dayStart = DateHelpers.startOfDay(date)
        return weightEntries.last { $0.date < dayStart }
    }

    /// Son 90 günün kilo kayıtları (grafik için).
    private var trendPoints: [WeightPoint] {
        let cutoff = DateHelpers.addingDays(-90, to: DateHelpers.startOfDay(.now))
        return weightEntries
            .filter { $0.date >= cutoff }
            .map { WeightPoint(date: $0.date, weight: $0.weight) }
    }

    // MARK: - Görünüm

    var body: some View {
        List {
            if let day, day.hasWorkout || day.hasPhotos {
                Section {
                    dayContextRow(for: day)
                }
                .listRowBackground(Theme.card)
            }

            Section {
                HStack(spacing: 12) {
                    Image(systemName: "scalemass")
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 24)
                    NumericInputField(
                        placeholder: L("Girilmedi", "Not set"),
                        text: $weightText,
                        unit: "kg",
                        keyboard: .decimalPad,
                        field: .bodyWeight,
                        focus: $focusedField
                    )
                }
                .padding(.vertical, 2)

                if case .invalid = weightInput {
                    Text(L("Geçerli bir kilo gir (20–400 kg).", "Enter a valid weight (20–400 kg)."))
                        .font(.caption)
                        .foregroundStyle(.red)
                } else if let previousWeight {
                    previousWeightRow(previousWeight)
                }
            } header: {
                Text(L("Vücut Ağırlığı", "Body Weight")).textCase(nil)
            }
            .listRowBackground(Theme.card)

            Section {
                ZStack(alignment: .topLeading) {
                    if noteText.isEmpty {
                        Text(L("Bugün nasıl hissettin? Antrenman, beslenme, uyku… aklına ne gelirse.", "How did you feel today? Training, food, sleep… anything on your mind."))
                            .font(.body)
                            .foregroundStyle(Theme.textSecondary.opacity(0.7))
                            .padding(.top, 8)
                            .padding(.leading, 5)
                            .allowsHitTesting(false)
                    }
                    TextEditor(text: $noteText)
                        .font(.body)
                        .foregroundStyle(Theme.textPrimary)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 180)
                        .focused($focusedField, equals: .journalNote)
                }
            } header: {
                Text(L("Günlük Not", "Journal Note")).textCase(nil)
            } footer: {
                Text(L("Not ve kilo otomatik kaydedilir; ikisi de isteğe bağlı, birini girmeden diğerini kaydedebilirsin.", "Notes and weight save automatically. Both are optional; you can save one without the other."))
            }
            .listRowBackground(Theme.card)

            if trendPoints.count >= 2 {
                Section {
                    trendChart
                } header: {
                    Text(L("Kilo Trendi · Son 90 gün", "Weight Trend · Last 90 days")).textCase(nil)
                }
                .listRowBackground(Theme.card)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .scrollDismissesKeyboard(.interactively)
        // Klavye araç çubuğu bu ekranda görünmediği için buton içeriğin altına, klavyenin hemen üstüne konur.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if focusedField != nil {
                doneBar
            }
        }
        // Yazmayı bıraktıktan kısa süre sonra kaydet.
        .task(id: noteText + "|" + weightText) {
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            save()
        }
        // Gün ya da sekme değişirken son hali kaçırma.
        .onDisappear { save() }
    }

    /// Yazarken klavyenin üstünde duran, kaydedip klavyeyi kapatan buton.
    private var doneBar: some View {
        HStack {
            Spacer()
            Button {
                save()
                focusedField = nil
            } label: {
                Label(L("Bitti", "Done"), systemImage: "checkmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.onAccent)
                    .padding(.horizontal, 20)
                    .frame(height: 44)
                    .background(Capsule().fill(Theme.accent))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Theme.background)
    }

    private func dayContextRow(for day: WorkoutDay) -> some View {
        HStack(spacing: 14) {
            if day.hasWorkout {
                Label(
                    day.title.isEmpty ? L("\(day.exercises.count) hareket", "\(day.exercises.count) exercises") : L("\(day.title) · \(day.exercises.count) hareket", "\(day.title) · \(day.exercises.count) exercises"),
                    systemImage: "dumbbell"
                )
            }
            if day.hasPhotos {
                Label(L("\(day.photos.count) fotoğraf", "\(day.photos.count) photos"), systemImage: "camera")
            }
            Spacer(minLength: 0)
        }
        .font(.subheadline)
        .foregroundStyle(Theme.textSecondary)
        .lineLimit(1)
    }

    private func previousWeightRow(_ previous: (date: Date, weight: Double)) -> some View {
        HStack(spacing: 6) {
            Text(L(
                "Önceki: \(WeightFormat.string(previous.weight)) kg · \(DateHelpers.shortDate(previous.date))",
                "Previous: \(WeightFormat.string(previous.weight)) kg · \(DateHelpers.shortDate(previous.date))"
            ))
            if case .valid(let current) = weightInput {
                let delta = current - previous.weight
                Text(deltaText(delta))
                    .foregroundStyle(delta == 0 ? Theme.textSecondary : Theme.accent)
            }
        }
        .font(.caption)
        .foregroundStyle(Theme.textSecondary)
    }

    private func deltaText(_ delta: Double) -> String {
        let rounded = (delta * 10).rounded() / 10
        if rounded == 0 { return L("· değişim yok", "· no change") }
        let sign = rounded > 0 ? "+" : "−"
        return "· \(sign)\(WeightFormat.string(abs(rounded))) kg"
    }

    private var trendChart: some View {
        Chart {
            ForEach(trendPoints) { point in
                LineMark(
                    x: .value("Tarih", point.date, unit: .day),
                    y: .value("kg", point.weight)
                )
                .foregroundStyle(Theme.accent)
                .interpolationMethod(.monotone)

                PointMark(
                    x: .value("Tarih", point.date, unit: .day),
                    y: .value("kg", point.weight)
                )
                .foregroundStyle(Theme.accent)
                .symbolSize(DateHelpers.isSameDay(point.date, date) ? 80 : 24)
            }
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .frame(height: 170)
        .padding(.vertical, 8)
    }

    // MARK: - Kaydetme

    private func save() {
        let weight: Double?
        switch weightInput {
        case .empty: weight = nil
        case .valid(let value): weight = value
        case .invalid: return
        }
        DayOperations.updateJournal(on: date, note: noteText, bodyWeight: weight, in: modelContext)
    }
}

private struct WeightPoint: Identifiable {
    let date: Date
    let weight: Double
    var id: Date { date }
}
