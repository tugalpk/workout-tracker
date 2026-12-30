import SwiftUI
import SwiftData

/// Ölçü ayrıntısını kendi gezinme yığınında, "Kapat" butonuyla gösterir.
struct MeasurementSheet: View {
    @Environment(\.dismiss) private var dismiss
    let type: MeasurementType

    var body: some View {
        NavigationStack {
            MeasurementDetailView(type: type)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(L("Kapat", "Close")) { dismiss() }
                    }
                }
        }
    }
}

/// Bir ölçünün notu, bağlı bölgeleri, grafiği ve tüm kayıtları.
struct MeasurementDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let type: MeasurementType

    /// Grafikte kapatılan bağlı bölgeler.
    @State private var hiddenGroupIDs: Set<UUID> = []
    @State private var isEditingGroups = false
    @State private var isRenaming = false
    @State private var renameText = ""
    @State private var isRenameTaken = false
    @State private var isConfirmingDelete = false

    /// Grafikte ölçünün yanına sığan bölgeler.
    private var chartGroups: [MuscleGroup] {
        Array(type.sortedMuscleGroups.prefix(ProgressChart.maxSeries - 1))
    }

    private var chartItems: [ProgressChart.Item] {
        let groups = chartGroups.enumerated().compactMap { index, group -> ProgressChart.Item? in
            guard !hiddenGroupIDs.contains(group.id) else { return nil }
            return ProgressChart.Item(source: .muscle(group), slot: index + 1)
        }
        return [ProgressChart.Item(source: .measurement(type), slot: 0)] + groups
    }

    var body: some View {
        // Silme sonrası sayfa kapanırken kayıtlara erişilmesin.
        if type.modelContext != nil {
            content
        }
    }

    private var content: some View {
        List {
            Section {
                MeasurementNoteField(type: type)
            } header: {
                Text(L("Not", "Note")).textCase(nil)
            }
            .listRowBackground(Theme.card)

            Section {
                Button {
                    isEditingGroups = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "figure.strengthtraining.traditional")
                            .foregroundStyle(Theme.textSecondary)
                        Text(groupSummary)
                            .foregroundStyle(type.muscleGroups.isEmpty ? Theme.accent : Theme.textPrimary)
                        Spacer()
                        Text(L("Düzenle", "Edit"))
                            .font(.subheadline)
                            .foregroundStyle(Theme.accent)
                    }
                }
            } header: {
                Text(L("Bağlı Bölgeler", "Linked Muscles")).textCase(nil)
            } footer: {
                if type.muscleGroups.isEmpty {
                    Text(L("Örn. Biceps ve Triceps'i bağlarsan set hacimleri ölçünün grafiğinde üst üste görünür.", "Link Biceps and Triceps, for example, to see their set volume over this measurement's chart."))
                } else if type.muscleGroups.count > chartGroups.count {
                    Text(L("Grafikte ilk \(chartGroups.count) bölge gösterilir.", "The chart shows the first \(chartGroups.count) muscles."))
                }
            }
            .listRowBackground(Theme.card)

            Section {
                if !chartGroups.isEmpty {
                    groupChips
                }
                ProgressChart(items: chartItems)
                NavigationLink {
                    ChartCompareView(initial: chartItems.map(\.source))
                } label: {
                    Label(L("Başka grafiklerle karşılaştır", "Compare with other charts"), systemImage: "chart.xyaxis.line")
                }
            } header: {
                Text(L("Grafik", "Chart")).textCase(nil)
            }
            .listRowBackground(Theme.card)
            .listRowSeparatorTint(Theme.border)

            entriesSection
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(type.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        renameText = type.displayName
                        isRenaming = true
                    } label: {
                        Label(L("Yeniden adlandır", "Rename"), systemImage: "pencil")
                    }
                    Button(role: .destructive) {
                        isConfirmingDelete = true
                    } label: {
                        Label(L("Ölçüyü sil", "Delete measurement"), systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel(L("Diğer", "More"))
            }
        }
        .sheet(isPresented: $isEditingGroups) {
            MuscleGroupSelectionView(
                exerciseName: type.displayName,
                initiallySelected: type.muscleGroups,
                question: L("\(type.displayName) ölçüsüne hangi bölgeler bağlansın?", "Which muscles should be linked to \(type.displayName)?")
            ) { groups in
                MeasurementOperations.setGroups(groups, for: type, in: modelContext)
            }
            .presentationBackground(Theme.background)
        }
        .alert(L("Ölçüyü Yeniden Adlandır", "Rename Measurement"), isPresented: $isRenaming) {
            TextField(L("Ölçü adı", "Measurement name"), text: $renameText)
            Button(L("Vazgeç", "Cancel"), role: .cancel) {}
            Button(L("Kaydet", "Save")) {
                let isEmpty = renameText.trimmed.isEmpty
                isRenameTaken = !MeasurementOperations.rename(type, to: renameText, in: modelContext) && !isEmpty
            }
        }
        .alert(L("Bu adda bir ölçü zaten var", "A measurement with this name already exists"), isPresented: $isRenameTaken) {
            Button(L("Tamam", "OK"), role: .cancel) {}
        }
        .alert(L("\(type.displayName) silinsin mi?", "Delete \(type.displayName)?"), isPresented: $isConfirmingDelete) {
            Button(L("Vazgeç", "Cancel"), role: .cancel) {}
            Button(L("Sil", "Delete"), role: .destructive) {
                dismiss()
                MeasurementOperations.delete(type, in: modelContext)
            }
        } message: {
            Text(L("Ölçü, notu ve \(type.entries.count) kaydı kalıcı olarak silinir.", "The measurement, its note and \(type.entries.count) entries are permanently deleted."))
        }
        .onDisappear { WorkoutOperations.save(modelContext) }
    }

    private var groupSummary: String {
        let names = type.sortedMuscleGroups.map(\.displayName)
        return names.isEmpty ? L("Bölge bağla", "Link muscles") : names.joined(separator: ", ")
    }

    /// Bağlı bölgelerin çizgisini açıp kapatır.
    private var groupChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(chartGroups.enumerated()), id: \.element.id) { index, group in
                    ChartChip(
                        title: group.displayName,
                        isOn: !hiddenGroupIDs.contains(group.id),
                        marker: (ProgressChart.symbol(slot: index + 1), ProgressChart.color(slot: index + 1))
                    ) {
                        if hiddenGroupIDs.contains(group.id) {
                            hiddenGroupIDs.remove(group.id)
                        } else {
                            hiddenGroupIDs.insert(group.id)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var entriesSection: some View {
        let entries = Array(type.sortedEntries.reversed())
        Section {
            if entries.isEmpty {
                Text(L("Henüz ölçü girilmedi. Günlük sekmesinden ekleyebilirsin.", "No entries yet. Add one from the Journal tab."))
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
            ForEach(entries) { entry in
                HStack {
                    Text(entry.day.map { DateHelpers.shortDate($0.date, withYear: true) } ?? "")
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    Text(verbatim: "\(WeightFormat.string(entry.value)) \(MeasurementType.unit)")
                        .font(.body.weight(.semibold).monospacedDigit())
                        .foregroundStyle(Theme.textPrimary)
                }
            }
            .onDelete { offsets in
                for entry in offsets.map({ entries[$0] }) {
                    MeasurementOperations.delete(entry, in: modelContext)
                }
            }
        } header: {
            Text(L("Kayıtlar", "Entries")).textCase(nil)
        }
        .listRowBackground(Theme.card)
        .listRowSeparatorTint(Theme.border)
    }
}
