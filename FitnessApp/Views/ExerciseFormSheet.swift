import SwiftUI
import SwiftData

/// Mevcut antrenmana yeni hareket (setleriyle) ekleme veya hareket adını düzenleme.
struct ExerciseFormSheet: View {
    enum Mode {
        case add(WorkoutDay)
        case edit(ExerciseEntry)
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let mode: Mode

    @State private var draft: DraftExercise
    @FocusState private var focusedField: FormField?

    init(mode: Mode) {
        self.mode = mode
        switch mode {
        case .add:
            _draft = State(initialValue: DraftExercise())
        case .edit(let exercise):
            _draft = State(initialValue: DraftExercise(name: exercise.name, sets: []))
        }
    }

    private var isEditing: Bool {
        switch mode {
        case .add: return false
        case .edit: return true
        }
    }

    private var canSave: Bool { !draft.trimmedName.isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                if isEditing {
                    Section {
                        TextField("Hareket adı", text: $draft.name)
                            .font(.headline)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                            .focused($focusedField, equals: .exerciseName(draft.id))
                    } header: {
                        Text("Hareket Adı").textCase(nil)
                    } footer: {
                        Text("Setleri listede dokunarak düzenleyebilir, sola kaydırarak silebilirsin.")
                    }
                    .listRowBackground(Theme.card)
                } else {
                    DraftExerciseSection(
                        exercise: $draft,
                        headerTitle: "Yeni Hareket",
                        focus: $focusedField
                    )
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(isEditing ? "Hareketi Düzenle" : "Hareket Ekle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { save() }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Bitti") { focusedField = nil }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func save() {
        switch mode {
        case .add(let workout):
            WorkoutOperations.addExercise(from: draft, to: workout, in: modelContext)
        case .edit(let exercise):
            exercise.name = draft.trimmedName
        }
        WorkoutOperations.save(modelContext)
        dismiss()
    }
}
