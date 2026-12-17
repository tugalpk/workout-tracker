import SwiftUI
import SwiftData

/// Hareket kütüphanesinden arayıp seçme ekranı.
/// - Daha önce kaydedilmiş hareketler son kullanılana göre listelenir.
/// - Arama metni kütüphanede yoksa "yeni hareket olarak ekle" seçeneği çıkar.
/// - Seçim, ad (`String`) olarak geri döner; kütüphane kaydı antrenman kaydedilince oluşur.
struct ExercisePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ExerciseDefinition.name) private var definitions: [ExerciseDefinition]

    let currentName: String
    let onPick: (String) -> Void

    @State private var searchText = ""
    @State private var isSearchPresented = false
    @State private var historyTarget: ExerciseDefinition?
    @State private var pendingGroupSelection: PendingExercise?
    @State private var finishedName: String?

    /// Hedef bölgesi henüz bilinmeyen, seçilmek üzere olan hareket.
    private struct PendingExercise: Identifiable {
        let id = UUID()
        let name: String
        let existing: ExerciseDefinition?
    }

    private var query: String { searchText.trimmed }

    /// Yalnızca en az bir kez kaydedilmiş hareketler (yarım kalan/boşalan kayıtlar gizlenir).
    private var library: [ExerciseDefinition] {
        definitions
            .filter { !$0.sessions.isEmpty }
            .sorted { ($0.lastPerformedDate ?? .distantPast) > ($1.lastPerformedDate ?? .distantPast) }
    }

    private var results: [ExerciseDefinition] {
        guard !query.isEmpty else { return library }
        return library.filter { $0.name.localizedStandardContains(query) }
    }

    private var exactMatch: ExerciseDefinition? {
        let key = ExerciseDefinition.normalize(query)
        return library.first { $0.normalizedName == key }
    }

    var body: some View {
        List {
            if !query.isEmpty && exactMatch == nil {
                Section {
                    Button {
                        choose(query)
                    } label: {
                        Label(L("“\(query)” yeni hareket olarak ekle", "Add “\(query)” as a new exercise"), systemImage: "plus.circle.fill")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                    }
                }
                .listRowBackground(Theme.card)
            }

            if library.isEmpty && query.isEmpty {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L("Henüz kayıtlı hareket yok", "No saved exercises yet"))
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Text(L("Yukarıdaki kutuya hareketin adını yaz. Bir kez kaydettiğin hareketler burada listelenir ve sonraki antrenmanlarda aratıp seçebilirsin.", "Type an exercise name in the box above. Exercises you save once are listed here, so you can search and pick them in future workouts."))
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .padding(.vertical, 6)
                }
                .listRowBackground(Theme.card)
            }

            if !results.isEmpty {
                Section {
                    ForEach(results) { definition in
                        Button {
                            choose(definition.name)
                        } label: {
                            LibraryRow(
                                definition: definition,
                                isCurrent: ExerciseDefinition.normalize(currentName) == definition.normalizedName
                            )
                        }
                        .swipeActions(edge: .trailing) {
                            Button {
                                historyTarget = definition
                            } label: {
                                Label(L("Geçmiş", "History"), systemImage: "clock.arrow.circlepath")
                            }
                            .tint(Color(hex: 0x4A4A5A))
                        }
                        .contextMenu {
                            Button {
                                historyTarget = definition
                            } label: {
                                Label(L("Geçmişi Gör", "View History"), systemImage: "clock.arrow.circlepath")
                            }
                        }
                    }
                } header: {
                    Text(query.isEmpty ? L("Son kullanılanlar", "Recently used") : L("Sonuçlar", "Results"))
                        .textCase(nil)
                } footer: {
                    Text(L("Geçmişi görmek için bir hareketi sola kaydır.", "Swipe an exercise left to see its history."))
                }
                .listRowBackground(Theme.card)
            } else if !query.isEmpty && !library.isEmpty {
                Section {
                    Text(L("“\(query)” ile eşleşen kayıtlı hareket yok.", "No saved exercise matches “\(query)”."))
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }
                .listRowBackground(Theme.card)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .searchable(
            text: $searchText,
            isPresented: $isSearchPresented,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: Text(L("Hareket ara veya yeni ad yaz", "Search or type a new name"))
        )
        .autocorrectionDisabled()
        .textInputAutocapitalization(.words)
        .onSubmit(of: .search) {
            guard !query.isEmpty else { return }
            choose(exactMatch?.name ?? query)
        }
        .navigationTitle(L("Hareket Seç", "Select Exercise"))
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $historyTarget) { definition in
            ExerciseHistoryView(definition: definition)
        }
        .onAppear {
            if library.isEmpty { isSearchPresented = true }
        }
        .sheet(item: $pendingGroupSelection, onDismiss: {
            if let name = finishedName {
                finishedName = nil
                pick(name)
            }
        }) { pending in
            MuscleGroupSelectionView(
                exerciseName: pending.name,
                initiallySelected: pending.existing?.muscleGroups ?? [],
                confirmTitle: L("Devam", "Continue")
            ) { groups in
                let definition = LibraryOperations.findOrCreate(named: pending.name, in: modelContext)
                MuscleOperations.setGroups(groups, for: definition, in: modelContext)
                finishedName = definition.name
            }
            .presentationBackground(Theme.background)
        }
    }

    /// Hareketin hedef bölgesi biliniyorsa doğrudan seçer, bilinmiyorsa önce sorar.
    private func choose(_ name: String) {
        let clean = name.trimmed
        guard !clean.isEmpty else { return }
        let existing = LibraryOperations.find(named: clean, in: modelContext)
        if let existing, !existing.muscleGroups.isEmpty {
            pick(existing.name)
        } else {
            pendingGroupSelection = PendingExercise(name: existing?.name ?? clean, existing: existing)
        }
    }

    private func pick(_ name: String) {
        onPick(name)
        dismiss()
    }
}

/// Kütüphane satırı: ad + son seans özeti.
private struct LibraryRow: View {
    let definition: ExerciseDefinition
    let isCurrent: Bool

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(definition.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                if let groups = definition.muscleGroupSummary {
                    Text(groups)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Theme.accent)
                        .lineLimit(1)
                }
                if let last = definition.sessions.first {
                    Text(L("Son: \(LibraryOperations.summary(of: last))", "Last: \(LibraryOperations.summary(of: last))"))
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            if isCurrent {
                Image(systemName: "checkmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
    }
}
