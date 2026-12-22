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

    /// Yeni sette alanlar boşken soluk gösterilen en ağır set.
    private let suggestion: SetSuggestion?

    @State private var weightText: String
    @State private var repsText: String
    @FocusState private var focusedField: FormField?

    private let weightStep = 2.5

    init(mode: Mode) {
        self.mode = mode
        switch mode {
        case .add(let exercise):
            suggestion = exercise.definition?.setSuggestion
            _weightText = State(initialValue: "")
            _repsText = State(initialValue: "")
        case .edit(let setEntry):
            suggestion = nil
            _weightText = State(initialValue: WeightFormat.string(setEntry.weight))
            _repsText = State(initialValue: String(setEntry.reps))
        }
    }

    /// Ağırlık boşsa ekranda görünen önerilen ağırlık geçerlidir (öneri yoksa 0 kg).
    private var enteredWeight: Double? {
        if weightText.trimmed.isEmpty, let suggestion { return suggestion.weight }
        return NumberParsing.weight(from: weightText)
    }

    /// Tekrar öneriden alınmaz: girilmemiş set kaydedilmez.
    private var canSave: Bool {
        enteredWeight != nil && NumberParsing.reps(from: repsText) != nil
    }

    private var footerText: String {
        if suggestion != nil {
            return L(
                "Soluk sayılar öneridir: en yüksek ağırlığın ve o ağırlıktaki en çok tekrarın. Kaydetmek için tekrarı gir. Ağırlığı boş bırakırsan önerilen ağırlık kaydedilir; vücut ağırlığı için 0 yaz.",
                "Dimmed numbers are a suggestion: your heaviest weight and your most reps at it. Enter reps to save. Leave weight empty to log the suggested weight; type 0 for bodyweight."
            )
        }
        return L("Ağırlığı boş bırakırsan 0 kg (vücut ağırlığı) olarak kaydedilir.", "Leave weight empty to log 0 kg (bodyweight).")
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
                        placeholder: suggestion?.weightText ?? "0",
                        text: $weightText,
                        unit: "kg",
                        keyboard: .decimalPad,
                        field: .setWeight,
                        onMinus: { adjustWeight(by: -weightStep) },
                        onPlus: { adjustWeight(by: weightStep) }
                    )
                    adjustRow(
                        title: L("Tekrar", "Reps"),
                        placeholder: suggestion?.repsText ?? "0",
                        text: $repsText,
                        unit: L("tekrar", "reps"),
                        keyboard: .numberPad,
                        field: .setReps,
                        onMinus: { adjustReps(by: -1) },
                        onPlus: { adjustReps(by: 1) }
                    )
                    if let suggestion, weightText.isEmpty, repsText.isEmpty {
                        Button {
                            weightText = suggestion.weightText
                            repsText = suggestion.repsText
                        } label: {
                            Label(
                                L(
                                    "Öneriyi kullan: \(suggestion.weightText) kg x \(suggestion.repsText)",
                                    "Use suggestion: \(suggestion.weightText) kg x \(suggestion.repsText)"
                                ),
                                systemImage: "arrow.down.circle"
                            )
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                        }
                    }
                } header: {
                    Text(headerText).textCase(nil)
                } footer: {
                    Text(footerText)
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
        placeholder: String,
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
                placeholder: placeholder,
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
        let current = enteredWeight ?? 0
        weightText = WeightFormat.string(max(0, current + delta))
    }

    private func adjustReps(by delta: Int) {
        let current = Int(repsText.trimmed) ?? suggestion?.reps ?? 0
        repsText = String(max(1, current + delta))
    }

    private func save() {
        guard
            let weight = enteredWeight,
            let reps = NumberParsing.reps(from: repsText)
        else { return }

        let records: [ExerciseRecords]
        switch mode {
        case .add(let exercise):
            records = WorkoutOperations.addSet(to: exercise, weight: weight, reps: reps, in: modelContext)
        case .edit(let setEntry):
            records = WorkoutOperations.update(setEntry, weight: weight, reps: reps, in: modelContext)
        }
        RecordCenter.shared.announce(records)
        dismiss()
    }
}
