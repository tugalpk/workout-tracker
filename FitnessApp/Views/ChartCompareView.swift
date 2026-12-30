import SwiftUI
import SwiftData

/// Karşılaştırma ekranını kendi gezinme yığınında, "Kapat" butonuyla gösterir.
struct ChartCompareSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ChartCompareView()
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(L("Kapat", "Close")) { dismiss() }
                    }
                }
        }
    }
}

/// İstenen ölçü, bölge, hareket ve vücut ağırlığı grafiklerini üst üste koyar.
struct ChartCompareView: View {
    @Query(sort: \WorkoutDay.date) private var days: [WorkoutDay]
    @Query(sort: [SortDescriptor(\MeasurementType.sortOrder), SortDescriptor(\MeasurementType.name)])
    private var types: [MeasurementType]
    @Query(sort: [SortDescriptor(\MuscleGroup.sortOrder), SortDescriptor(\MuscleGroup.name)])
    private var groups: [MuscleGroup]
    @Query(sort: \ExerciseDefinition.name) private var exercises: [ExerciseDefinition]

    private static let selectionKey = "chart.comparison"

    /// Her renk sırasındaki kaynağın kimliği; boş sıra `nil`.
    @State private var slots: [String?]

    /// - Parameter initial: Başta seçili kaynaklar. Boşsa son karşılaştırma açılır.
    init(initial: [ChartSource] = []) {
        var ids: [String?] = initial.map(\.id)
        if ids.isEmpty {
            let saved = UserDefaults.standard.stringArray(forKey: Self.selectionKey) ?? []
            ids = saved.map { $0.isEmpty ? nil : $0 }
        }
        ids = Array(ids.prefix(ProgressChart.maxSeries))
        _slots = State(initialValue: ids + Array(repeating: nil, count: ProgressChart.maxSeries - ids.count))
    }

    private var sections: [(title: String, sources: [ChartSource])] {
        [
            (L("Vücut", "Body"), [.bodyWeight] + types.map { .measurement($0) }),
            (L("Bölgeler", "Muscles"), groups.map { .muscle($0) }),
            (L("Hareketler", "Exercises"), exercises.filter { !$0.sessions.isEmpty }.map { .exercise($0) })
        ]
    }

    var body: some View {
        let sections = sections
        let available = Dictionary(
            sections.flatMap(\.sources).map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let items = slots.enumerated().compactMap { index, id -> ProgressChart.Item? in
            guard let id, let source = available[id] else { return nil }
            return ProgressChart.Item(source: source, slot: index)
        }

        List {
            Section {
                if items.isEmpty {
                    Text(L("Üst üste görmek istediklerini aşağıdan seç.", "Pick what you want to overlay from the list below."))
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: 120)
                } else {
                    ProgressChart(items: items, days: days)
                }
            }
            .listRowBackground(Theme.card)

            ForEach(sections.filter { !$0.sources.isEmpty }, id: \.title) { section in
                Section {
                    ForEach(section.sources) { source in
                        sourceRow(source, isFull: items.count >= ProgressChart.maxSeries, available: Set(available.keys))
                    }
                } header: {
                    Text(section.title).textCase(nil)
                }
                .listRowBackground(Theme.card)
                .listRowSeparatorTint(Theme.border)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(L("Karşılaştır", "Compare"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func sourceRow(_ source: ChartSource, isFull: Bool, available: Set<String>) -> some View {
        let slot = slots.firstIndex(of: source.id)
        return Button {
            toggle(source, available: available)
        } label: {
            HStack(spacing: 10) {
                Text(source.title)
                    .foregroundStyle(slot == nil && isFull ? Theme.textSecondary : Theme.textPrimary)
                Spacer()
                if let slot {
                    ProgressChart.symbol(slot: slot)
                        .fill(ProgressChart.color(slot: slot))
                        .frame(width: 12, height: 12)
                }
                Image(systemName: slot == nil ? "circle" : "checkmark.circle.fill")
                    .foregroundStyle(slot == nil ? Theme.textSecondary : Theme.accent)
            }
        }
        .disabled(slot == nil && isFull)
        .accessibilityAddTraits(slot == nil ? [] : .isSelected)
    }

    private func toggle(_ source: ChartSource, available: Set<String>) {
        if let index = slots.firstIndex(of: source.id) {
            slots[index] = nil
        } else if let free = slots.firstIndex(where: { id in id.map { !available.contains($0) } ?? true }) {
            // Silinmiş bir kaynağın sırası da boş sayılır.
            slots[free] = source.id
        }
        UserDefaults.standard.set(slots.map { $0 ?? "" }, forKey: Self.selectionKey)
    }
}
