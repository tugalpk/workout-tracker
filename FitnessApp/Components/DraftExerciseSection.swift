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
    case bodyWeight
    case journalNote
    case measurement(UUID)
    case measurementNote(UUID)
}

/// Bir hareket taslağını (ad + setler) düzenleyen `Form` bölümü.
/// `AddWorkoutSheet` ve `ExerciseFormSheet` tarafından ortak kullanılır.
///
/// Hareket adı serbest metin yerine kütüphaneden aranarak seçilir. Seçilen hareketin
/// önceki seansı varsa özeti gösterilir; boş setlerde hareketin en ağır seti soluk öneri olarak çıkar.
struct DraftExerciseSection: View {
    @Environment(\.modelContext) private var modelContext

    @Binding var exercise: DraftExercise
    let headerTitle: String
    /// Antrenmanın tarihi: "önceki seans" bu günden öncekiler arasından bulunur.
    let referenceDate: Date
    var focus: FocusState<FormField?>.Binding
    var canRemove: Bool = false
    var onRemove: () -> Void = {}

    var body: some View {
        Section {
            NavigationLink {
                ExercisePickerView(currentName: exercise.name) { name in
                    applyPick(name)
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Theme.textSecondary)
                    Text(exercise.trimmedName.isEmpty ? L("Hareket seç veya ara", "Select or search exercise") : exercise.name)
                        .font(.headline)
                        .foregroundStyle(exercise.trimmedName.isEmpty ? Theme.textSecondary : Theme.textPrimary)
                }
            }

            if let previous = exercise.previousSummary {
                Label(L("Önceki: \(previous)", "Previous: \(previous)"), systemImage: "clock.arrow.circlepath")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(2)
            }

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
                Label(L("Set Ekle", "Add Set"), systemImage: "plus.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
        } header: {
            HStack {
                Text(headerTitle)
                Spacer()
                if canRemove {
                    Button(L("Kaldır", "Remove"), role: .destructive, action: onRemove)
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

    private func applyPick(_ name: String) {
        exercise.name = name
        let previous = LibraryOperations.latestSession(forName: name, before: referenceDate, in: modelContext)
        exercise.previousSummary = previous.map { LibraryOperations.summary(of: $0) }

        let suggestion = LibraryOperations.find(named: name, in: modelContext)?.setSuggestion
        exercise.suggestion = suggestion

        if exercise.sets.allSatisfy(\.isEmpty) {
            // Henüz bir şey girilmediyse önceki seanstaki kadar boş set aç.
            let count = max(1, previous?.sets.count ?? 1)
            exercise.sets = (0..<count).map { _ in DraftSet(suggestion: suggestion) }
        } else {
            for index in exercise.sets.indices {
                exercise.sets[index].suggestion = suggestion
            }
        }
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
                placeholder: draftSet.suggestion?.weightText ?? "0",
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
                placeholder: draftSet.suggestion?.repsText ?? "0",
                text: $draftSet.repsText,
                unit: L("tekrar", "reps"),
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
            TextField(placeholder, text: $text, prompt: Text(placeholder).foregroundStyle(Theme.placeholder))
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
