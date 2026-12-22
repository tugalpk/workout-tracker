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

    private var referenceDate: Date {
        switch mode {
        case .add(let workout): return workout.date
        case .edit(let exercise): return exercise.workoutDay?.date ?? .now
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                if isEditing {
                    Section {
                        NavigationLink {
                            ExercisePickerView(currentName: draft.name) { name in
                                draft.name = name
                            }
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "magnifyingglass")
                                    .foregroundStyle(Theme.textSecondary)
                                Text(draft.name)
                                    .font(.headline)
                                    .foregroundStyle(Theme.textPrimary)
                            }
                        }
                    } header: {
                        Text(L("Hareket", "Exercise")).textCase(nil)
                    } footer: {
                        Text(L("Bu günkü kaydı kütüphanedeki başka bir harekete taşır. Hareketin adını tüm geçmişte düzeltmek için hareket geçmişindeki kalem simgesini kullan.", "Moves this day's entry to another exercise in your library. To rename the exercise across all history, use the pencil icon in its history."))
                    }
                    .listRowBackground(Theme.card)
                } else {
                    DraftExerciseSection(
                        exercise: $draft,
                        headerTitle: L("Yeni Hareket", "New Exercise"),
                        referenceDate: referenceDate,
                        focus: $focusedField
                    )
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(isEditing ? L("Hareketi Değiştir", "Change Exercise") : L("Hareket Ekle", "Add Exercise"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Vazgeç", "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Kaydet", "Save")) { save() }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(L("Bitti", "Done")) { focusedField = nil }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func save() {
        switch mode {
        case .add(let workout):
            let records = WorkoutOperations.addExercise(from: draft, to: workout, in: modelContext)
            RecordCenter.shared.announce(records)
        case .edit(let exercise):
            LibraryOperations.relink(exercise, toName: draft.trimmedName, in: modelContext)
        }
        WorkoutOperations.save(modelContext)
        dismiss()
    }
}
