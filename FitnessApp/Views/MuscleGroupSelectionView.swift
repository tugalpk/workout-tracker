import SwiftUI
import SwiftData

/// "Bu hareket hangi bölgeyi çalıştırıyor?" seçimi.
/// Hazır bölgelerden birden fazlası seçilebilir; listede olmayan bölge eklenebilir.
struct MuscleGroupSelectionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: [SortDescriptor(\MuscleGroup.sortOrder), SortDescriptor(\MuscleGroup.name)])
    private var groups: [MuscleGroup]

    let exerciseName: String
    let question: String?
    let confirmTitle: String
    let onDone: ([MuscleGroup]) -> Void

    @State private var selectedIDs: Set<UUID>
    @State private var newGroupName = ""
    @FocusState private var isNewGroupFocused: Bool

    init(
        exerciseName: String,
        initiallySelected: [MuscleGroup],
        question: String? = nil,
        confirmTitle: String = L("Kaydet", "Save"),
        onDone: @escaping ([MuscleGroup]) -> Void
    ) {
        self.exerciseName = exerciseName
        self.question = question
        self.confirmTitle = confirmTitle
        self.onDone = onDone
        _selectedIDs = State(initialValue: Set(initiallySelected.map(\.id)))
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(groups) { group in
                        Button {
                            toggle(group)
                        } label: {
                            HStack {
                                Text(group.displayName)
                                    .foregroundStyle(Theme.textPrimary)
                                Spacer()
                                Image(systemName: selectedIDs.contains(group.id) ? "checkmark.circle.fill" : "circle")
                                    .font(.title3)
                                    .foregroundStyle(selectedIDs.contains(group.id) ? Theme.accent : Theme.textSecondary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing) {
                            if !group.isBuiltIn {
                                Button(role: .destructive) {
                                    selectedIDs.remove(group.id)
                                    MuscleOperations.delete(group, in: modelContext)
                                } label: {
                                    Label(L("Sil", "Delete"), systemImage: "trash")
                                }
                            }
                        }
                    }
                } header: {
                    Text(question ?? L("\(exerciseName) hangi bölgeyi çalıştırıyor?", "Which muscles does \(exerciseName) work?"))
                        .textCase(nil)
                } footer: {
                    Text(L("Birden fazla seçebilirsin. Kendi eklediğin bölgeleri sola kaydırarak silebilirsin.", "You can pick more than one. Swipe left to delete muscles you added."))
                }
                .listRowBackground(Theme.card)

                Section {
                    HStack(spacing: 10) {
                        TextField(L("Örn. Kalça", "e.g. Glutes"), text: $newGroupName)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                            .focused($isNewGroupFocused)
                            .onSubmit(addGroup)
                        Button(L("Ekle", "Add"), action: addGroup)
                            .fontWeight(.semibold)
                            .disabled(newGroupName.trimmed.isEmpty)
                    }
                } header: {
                    Text(L("Listede yok mu? Yeni bölge ekle", "Not listed? Add a new one")).textCase(nil)
                }
                .listRowBackground(Theme.card)
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle(L("Hedef Bölge", "Target Muscle"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Vazgeç", "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(confirmTitle) {
                        onDone(groups.filter { selectedIDs.contains($0.id) })
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func toggle(_ group: MuscleGroup) {
        if selectedIDs.contains(group.id) {
            selectedIDs.remove(group.id)
        } else {
            selectedIDs.insert(group.id)
        }
    }

    private func addGroup() {
        guard let group = MuscleOperations.findOrCreate(named: newGroupName, in: modelContext) else { return }
        WorkoutOperations.save(modelContext)
        selectedIDs.insert(group.id)
        newGroupName = ""
        isNewGroupFocused = false
    }
}
