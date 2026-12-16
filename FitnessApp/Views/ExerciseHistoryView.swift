import SwiftUI
import SwiftData
import Charts

/// Bir hareketin tüm geçmişi: özet, en ağır set grafiği ve seans seans setler.
struct ExerciseHistoryView: View {
    @Environment(\.modelContext) private var modelContext

    @State private var definition: ExerciseDefinition
    @State private var isRenaming = false
    @State private var renameText = ""

    init(definition: ExerciseDefinition) {
        _definition = State(initialValue: definition)
    }

    private var sessions: [ExerciseEntry] { definition.sessions }

    /// Grafik için: her seansın en ağır seti, eskiden yeniye.
    private var chartPoints: [ChartPoint] {
        sessions.reversed().compactMap { entry in
            guard let date = entry.workoutDay?.date,
                  let top = entry.sets.map(\.weight).max(), top > 0 else { return nil }
            return ChartPoint(id: entry.id, date: date, weight: top)
        }
    }

    var body: some View {
        List {
            Section {
                summaryGrid
            }
            .listRowBackground(Theme.card)

            if chartPoints.count >= 2 {
                Section {
                    chart
                } header: {
                    Text("En ağır set (kg)").textCase(nil)
                }
                .listRowBackground(Theme.card)
            }

            if sessions.isEmpty {
                Section {
                    Text("Bu hareket için henüz kayıtlı seans yok.")
                        .foregroundStyle(Theme.textSecondary)
                }
                .listRowBackground(Theme.card)
            }

            ForEach(sessions) { entry in
                Section {
                    if entry.sortedSets.isEmpty {
                        Text("Set girilmemiş")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    ForEach(entry.sortedSets) { setEntry in
                        HStack(spacing: 10) {
                            Text("Set \(setEntry.setNumber):")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(Theme.textSecondary)
                            Text("\(WeightFormat.string(setEntry.weight)) kg x \(setEntry.reps) tekrar")
                                .font(.body.weight(.semibold).monospacedDigit())
                                .foregroundStyle(Theme.textPrimary)
                            Spacer(minLength: 0)
                            if setEntry.isCompleted {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Theme.accent)
                            }
                        }
                    }
                } header: {
                    sessionHeader(for: entry)
                }
                .listRowBackground(Theme.card)
                .listRowSeparatorTint(Theme.border)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(definition.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    renameText = definition.name
                    isRenaming = true
                } label: {
                    Image(systemName: "pencil")
                }
                .accessibilityLabel("Yeniden adlandır")
            }
        }
        .alert("Hareketi Yeniden Adlandır", isPresented: $isRenaming) {
            TextField("Hareket adı", text: $renameText)
            Button("Vazgeç", role: .cancel) {}
            Button("Kaydet") {
                definition = LibraryOperations.rename(definition, to: renameText, in: modelContext)
            }
        } message: {
            Text("Tüm geçmiş kayıtlar yeni adla güncellenir. Aynı adda başka bir hareket varsa ikisi birleştirilir.")
        }
    }

    // MARK: - Parçalar

    private var summaryGrid: some View {
        HStack(spacing: 0) {
            statTile(title: "Seans", value: "\(sessions.count)")
            Divider().overlay(Theme.border)
            statTile(
                title: "En ağır set",
                value: definition.bestSet.map { "\(WeightFormat.string($0.weight))×\($0.reps)" } ?? "–"
            )
            Divider().overlay(Theme.border)
            statTile(
                title: "Tahmini 1RM",
                value: definition.bestEstimatedOneRepMax.map { "\(WeightFormat.string(($0 * 2).rounded() / 2)) kg" } ?? "–"
            )
        }
        .padding(.vertical, 6)
    }

    private func statTile(title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline.monospacedDigit())
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var chart: some View {
        Chart {
            ForEach(chartPoints) { point in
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
            }
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .frame(height: 180)
        .padding(.vertical, 8)
    }

    private func sessionHeader(for entry: ExerciseEntry) -> some View {
        HStack {
            Text(entry.workoutDay.map { DateHelpers.longDayTitle($0.date) } ?? "")
            Spacer()
            if let title = entry.workoutDay?.title, !title.isEmpty {
                Text(title)
            }
        }
        .textCase(nil)
    }
}

private struct ChartPoint: Identifiable {
    let id: UUID
    let date: Date
    let weight: Double
}
