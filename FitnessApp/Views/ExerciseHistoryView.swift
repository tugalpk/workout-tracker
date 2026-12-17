import SwiftUI
import SwiftData
import Charts

/// Bir hareketin tüm geçmişi: özet, en ağır set grafiği ve seans seans setler.
struct ExerciseHistoryView: View {
    @Environment(\.modelContext) private var modelContext

    @State private var definition: ExerciseDefinition
    @State private var isRenaming = false
    @State private var renameText = ""
    @State private var isEditingGroups = false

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
                Button {
                    isEditingGroups = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "figure.strengthtraining.traditional")
                            .foregroundStyle(Theme.textSecondary)
                        Text(definition.muscleGroupSummary ?? L("Hedef bölge ekle", "Add target muscle"))
                            .foregroundStyle(definition.muscleGroups.isEmpty ? Theme.accent : Theme.textPrimary)
                        Spacer()
                        Text(L("Düzenle", "Edit"))
                            .font(.subheadline)
                            .foregroundStyle(Theme.accent)
                    }
                }
            } header: {
                Text(L("Hedef Bölge", "Target Muscle")).textCase(nil)
            }
            .listRowBackground(Theme.card)

            Section {
                summaryGrid
            }
            .listRowBackground(Theme.card)

            if chartPoints.count >= 2 {
                Section {
                    chart
                } header: {
                    Text(L("En ağır set (kg)", "Heaviest set (kg)")).textCase(nil)
                }
                .listRowBackground(Theme.card)
            }

            if sessions.isEmpty {
                Section {
                    Text(L("Bu hareket için henüz kayıtlı seans yok.", "No sessions logged for this exercise yet."))
                        .foregroundStyle(Theme.textSecondary)
                }
                .listRowBackground(Theme.card)
            }

            ForEach(sessions) { entry in
                Section {
                    if entry.sortedSets.isEmpty {
                        Text(L("Set girilmemiş", "No sets logged"))
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    ForEach(entry.sortedSets) { setEntry in
                        HStack(spacing: 10) {
                            Text("Set \(setEntry.setNumber):")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(Theme.textSecondary)
                            Text(L("\(WeightFormat.string(setEntry.weight)) kg x \(setEntry.reps) tekrar", "\(WeightFormat.string(setEntry.weight)) kg x \(setEntry.reps) reps"))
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
                .accessibilityLabel(L("Yeniden adlandır", "Rename"))
            }
        }
        .sheet(isPresented: $isEditingGroups) {
            MuscleGroupSelectionView(
                exerciseName: definition.name,
                initiallySelected: definition.muscleGroups
            ) { groups in
                MuscleOperations.setGroups(groups, for: definition, in: modelContext)
            }
            .presentationBackground(Theme.background)
        }
        .alert(L("Hareketi Yeniden Adlandır", "Rename Exercise"), isPresented: $isRenaming) {
            TextField(L("Hareket adı", "Exercise name"), text: $renameText)
            Button(L("Vazgeç", "Cancel"), role: .cancel) {}
            Button(L("Kaydet", "Save")) {
                definition = LibraryOperations.rename(definition, to: renameText, in: modelContext)
            }
        } message: {
            Text(L("Tüm geçmiş kayıtlar yeni adla güncellenir. Aynı adda başka bir hareket varsa ikisi birleştirilir.", "All past entries are updated with the new name. If another exercise has the same name, the two are merged."))
        }
    }

    // MARK: - Parçalar

    private var summaryGrid: some View {
        HStack(spacing: 0) {
            statTile(title: L("Seans", "Sessions"), value: "\(sessions.count)")
            Divider().overlay(Theme.border)
            statTile(
                title: L("En ağır set", "Heaviest set"),
                value: definition.bestSet.map { "\(WeightFormat.string($0.weight))×\($0.reps)" } ?? "–"
            )
            Divider().overlay(Theme.border)
            statTile(
                title: L("Tahmini 1RM", "Estimated 1RM"),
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
