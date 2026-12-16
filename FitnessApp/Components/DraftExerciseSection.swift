import SwiftUI
import UIKit

/// Form ekranlarında klavye odağını yönetmek için alan kimlikleri.
enum FormField: Hashable {
    case title
    case exerciseName(UUID)
    case weight(UUID)
    case reps(UUID)
    case setWeight
    case setReps
}

/// Bir hareket taslağını (ad + setler) düzenleyen `Form` bölümü.
/// `AddWorkoutSheet` ve `ExerciseFormSheet` tarafından ortak kullanılır.
struct DraftExerciseSection: View {
    @Binding var exercise: DraftExercise
    let headerTitle: String
    var focus: FocusState<FormField?>.Binding
    var canRemove: Bool = false
    var onRemove: () -> Void = {}

    var body: some View {
        Section {
            TextField("Hareket adı (örn. Bench Press)", text: $exercise.name)
                .font(.headline)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .focused(focus, equals: .exerciseName(exercise.id))

            ForEach($exercise.sets) { $draftSet in
                DraftSetRow(
                    number: setNumber(for: draftSet.id),
                    draftSet: $draftSet,
                    focus: focus
                )
            }
            .onDelete { offsets in
                exercise.sets.remove(atOffsets: offsets)
            }

            Button {
                withAnimation(.snappy(duration: 0.2)) {
                    exercise.addSet()
                }
            } label: {
                Label("Set Ekle", systemImage: "plus.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
        } header: {
            HStack {
                Text(headerTitle)
                Spacer()
                if canRemove {
                    Button("Kaldır", role: .destructive, action: onRemove)
                        .font(.caption.weight(.semibold))
                }
            }
            .textCase(nil)
        }
        .listRowBackground(Theme.card)
    }

    private func setNumber(for id: UUID) -> Int {
        (exercise.sets.firstIndex { $0.id == id } ?? 0) + 1
    }
}

/// "Set 1 | [ 80 kg ] x [ 8 tekrar ]" giriş satırı.
struct DraftSetRow: View {
    let number: Int
    @Binding var draftSet: DraftSet
    var focus: FocusState<FormField?>.Binding

    var body: some View {
        HStack(spacing: 10) {
            Text("Set \(number)")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 46, alignment: .leading)

            NumericInputField(
                placeholder: "0",
                text: $draftSet.weightText,
                unit: "kg",
                keyboard: .decimalPad,
                field: .weight(draftSet.id),
                focus: focus
            )

            Text("x")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)

            NumericInputField(
                placeholder: "0",
                text: $draftSet.repsText,
                unit: "tekrar",
                keyboard: .numberPad,
                field: .reps(draftSet.id),
                focus: focus
            )
        }
        .padding(.vertical, 2)
    }
}

/// Antrenman sırasında rahat kullanım için büyük dokunma alanlı sayısal giriş kutusu.
struct NumericInputField: View {
    let placeholder: String
    @Binding var text: String
    let unit: String
    let keyboard: UIKeyboardType
    let field: FormField
    var focus: FocusState<FormField?>.Binding

    private var isFocused: Bool { focus.wrappedValue == field }

    var body: some View {
        HStack(spacing: 4) {
            TextField(placeholder, text: $text)
                .keyboardType(keyboard)
                .multilineTextAlignment(.trailing)
                .font(.body.weight(.semibold).monospacedDigit())
                .foregroundStyle(Theme.textPrimary)
                .focused(focus, equals: field)
            Text(unit)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Theme.background)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(isFocused ? Theme.accent : Theme.border, lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onTapGesture { focus.wrappedValue = field }
    }
}
