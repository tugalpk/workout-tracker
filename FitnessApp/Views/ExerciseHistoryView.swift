import SwiftUI
import SwiftData

/// Bir hareketin tüm geçmişi: özet, grafik ve seans seans setler.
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

    /// Grafik en az iki farklı günde ağırlıklı set varsa gösterilir.
    private var hasChart: Bool {
        let dates = ChartSource.exercise(definition).samples.filter { $0.weight > 0 }.map(\.date)
        return Set(dates).count >= 2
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

            if hasChart {
                Section {
                    ProgressChart(source: .exercise(definition), allowsHeaviest: true)
                } header: {
                    Text(L("Grafik (kg)", "Chart (kg)")).textCase(nil)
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
