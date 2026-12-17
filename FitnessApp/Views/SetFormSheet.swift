import SwiftUI
import SwiftData
import UIKit

/// Tek bir seti ekleme / düzenleme.
/// Salonda tek elle kullanım için −/+ butonları (2,5 kg ve 1 tekrar adımlı) içerir.
struct SetFormSheet: View {
    enum Mode {
        case add(ExerciseEntry)
        case edit(SetEntry)
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let mode: Mode

    @State private var weightText: String
    @State private var repsText: String
    @FocusState private var focusedField: FormField?

    private let weightStep = 2.5

    init(mode: Mode) {
        self.mode = mode
        switch mode {
        case .add(let exercise):
            // Yeni set, bu hareketteki son setle; hiç set yoksa önceki seansın ilk setiyle başlar.
            let previousFirst = exercise.definition?
                .latestSession(before: exercise.workoutDay?.date)?
                .sortedSets.first
            let last = exercise.sortedSets.last ?? previousFirst
            _weightText = State(initialValue: last.map { WeightFormat.string($0.weight) } ?? "")
            _repsText = State(initialValue: last.map { String($0.reps) } ?? "")
        case .edit(let setEntry):
            _weightText = State(initialValue: WeightFormat.string(setEntry.weight))
            _repsText = State(initialValue: String(setEntry.reps))
        }
    }

    private var canSave: Bool {
        NumberParsing.weight(from: weightText) != nil && NumberParsing.reps(from: repsText) != nil
    }

    private var headerText: String {
        switch mode {
        case .add(let exercise):
            return "\(exercise.name) · Set \(exercise.sets.count + 1)"
        case .edit(let setEntry):
            return "\(setEntry.exercise?.name ?? L("Hareket", "Exercise")) · Set \(setEntry.setNumber)"
        }
    }

    private var titleText: String {
        switch mode {
        case .add: return L("Yeni Set", "New Set")
        case .edit: return L("Seti Düzenle", "Edit Set")
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    adjustRow(
                        title: L("Ağırlık", "Weight"),
                        text: $weightText,
                        unit: "kg",
                        keyboard: .decimalPad,
                        field: .setWeight,
                        onMinus: { adjustWeight(by: -weightStep) },
                        onPlus: { adjustWeight(by: weightStep) }
                    )
                    adjustRow(
                        title: L("Tekrar", "Reps"),
                        text: $repsText,
                        unit: L("tekrar", "reps"),
                        keyboard: .numberPad,
                        field: .setReps,
                        onMinus: { adjustReps(by: -1) },
                        onPlus: { adjustReps(by: 1) }
                    )
                } header: {
                    Text(headerText).textCase(nil)
                } footer: {
                    Text(L("Ağırlığı boş bırakırsan 0 kg (vücut ağırlığı) olarak kaydedilir.", "Leave weight empty to log 0 kg (bodyweight)."))
                }
                .listRowBackground(Theme.card)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle(titleText)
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

    private func adjustRow(
        title: String,
        text: Binding<String>,
        unit: String,
        keyboard: UIKeyboardType,
        field: FormField,
        onMinus: @escaping () -> Void,
        onPlus: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 58, alignment: .leading)

            roundButton(systemName: "minus", action: onMinus)

            NumericInputField(
                placeholder: "0",
                text: text,
                unit: unit,
                keyboard: keyboard,
                field: field,
                focus: $focusedField
            )

            roundButton(systemName: "plus", action: onPlus)
        }
        .padding(.vertical, 4)
    }

    private func roundButton(systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.body.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
                .frame(width: 38, height: 38)
                .background(Circle().fill(Theme.background))
                .overlay(Circle().strokeBorder(Theme.border, lineWidth: 1))
        }
        .buttonStyle(.borderless)
    }

    private func adjustWeight(by delta: Double) {
        let current = NumberParsing.weight(from: weightText) ?? 0
        weightText = WeightFormat.string(max(0, current + delta))
    }

    private func adjustReps(by delta: Int) {
        let current = Int(repsText.trimmed) ?? 0
        repsText = String(max(1, current + delta))
    }

    private func save() {
        guard
            let weight = NumberParsing.weight(from: weightText),
            let reps = NumberParsing.reps(from: repsText)
        else { return }

        switch mode {
        case .add(let exercise):
            WorkoutOperations.addSet(to: exercise, weight: weight, reps: reps, in: modelContext)
        case .edit(let setEntry):
            setEntry.weight = weight
            setEntry.reps = reps
            WorkoutOperations.save(modelContext)
        }
        dismiss()
    }
}
