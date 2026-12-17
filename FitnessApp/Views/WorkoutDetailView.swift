import SwiftUI
import SwiftData

/// Seçili günün antrenmanı: başlık + hareket kartları + set listeleri.
///
/// Varsayılan olarak görüntüleme modunda açılır; ekleme/düzenleme/silme kontrolleri
/// yalnızca "Düzenle"ye basınca görünür. Böylece geçmiş günleri incelerken ekran sade kalır.
struct WorkoutDetailView: View {
    @Environment(\.modelContext) private var modelContext
    let workout: WorkoutDay
    @Binding var activeSheet: WorkoutSheet?

    @State private var isRenaming = false
    @State private var renameText = ""
    @State private var isConfirmingDelete = false
    @State private var isEditing = false

    var body: some View {
        List {
            Section {
                header
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4))

            ForEach(workout.sortedExercises) { exercise in
                ExerciseCardSection(
                    exercise: exercise,
                    isEditing: isEditing,
                    onEdit: { activeSheet = .editExercise(exercise) },
                    onDelete: {
                        withAnimation { WorkoutOperations.delete(exercise, in: modelContext) }
                    },
                    onAddSet: { activeSheet = .newSet(exercise) },
                    onEditSet: { setEntry in activeSheet = .editSet(setEntry) },
                    onDeleteSet: { setEntry in
                        withAnimation { WorkoutOperations.delete(setEntry, in: modelContext) }
                    },
                    onShowHistory: {
                        activeSheet = .history(LibraryOperations.definition(for: exercise, in: modelContext))
                    }
                )
            }

            if isEditing {
                Section {
                    Button {
                        activeSheet = .newExercise(workout)
                    } label: {
                        Label(L("Hareket Ekle", "Add Exercise"), systemImage: "plus")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                            .frame(maxWidth: .infinity)
                    }
                }
                .listRowBackground(Theme.card)
            } else if workout.exercises.isEmpty {
                Section {
                    Text(L(
                        "Bu antrenmanda henüz hareket yok. Eklemek için Düzenle'ye dokun.",
                        "No exercises in this workout yet. Tap Edit to add some."
                    ))
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                }
                .listRowBackground(Theme.card)
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(14)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .alert(L("Antrenman Adı", "Workout Name"), isPresented: $isRenaming) {
            TextField(L("Örn. Push Day", "e.g. Push Day"), text: $renameText)
            Button(L("Vazgeç", "Cancel"), role: .cancel) {}
            Button(L("Kaydet", "Save")) {
                let newTitle = renameText.trimmed
                if !newTitle.isEmpty {
                    workout.title = newTitle
                    WorkoutOperations.save(modelContext)
                }
            }
        }
        .confirmationDialog(
            L("Bu antrenman silinsin mi?", "Delete this workout?"),
            isPresented: $isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button(L("Antrenmanı Sil", "Delete Workout"), role: .destructive) {
                withAnimation { WorkoutOperations.deleteWorkout(of: workout, in: modelContext) }
            }
        } message: {
            Text(L("Tüm hareketler ve setler kalıcı olarak silinecek. Bu güne ait günlük notun, kilon ve fotoğrafların silinmez.", "All exercises and sets will be permanently deleted. This day's journal note, weight and photos stay."))
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(DateHelpers.longDayTitle(workout.date).uppercased())
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                Text(workout.title.isEmpty ? L("Antrenman", "Workout") : workout.title)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Text(summary)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }

            Spacer(minLength: 0)

            HStack(spacing: 8) {
                if isEditing {
                    Menu {
                        Button {
                            renameText = workout.title
                            isRenaming = true
                        } label: {
                            Label(L("Adı Düzenle", "Rename"), systemImage: "pencil")
                        }
                        Divider()
                        Button(role: .destructive) {
                            isConfirmingDelete = true
                        } label: {
                            Label(L("Antrenmanı Sil", "Delete Workout"), systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(Theme.card))
                            .overlay(Circle().strokeBorder(Theme.border, lineWidth: 1))
                    }
                    .buttonStyle(.borderless)
                }

                Button {
                    withAnimation(.snappy(duration: 0.25)) {
                        isEditing.toggle()
                    }
                } label: {
                    Text(isEditing ? L("Bitti", "Done") : L("Düzenle", "Edit"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isEditing ? Theme.onAccent : Theme.textPrimary)
                        .padding(.horizontal, 14)
                        .frame(height: 36)
                        .background(Capsule().fill(isEditing ? Theme.accent : Theme.card))
                        .overlay(Capsule().strokeBorder(isEditing ? Color.clear : Theme.border, lineWidth: 1))
                }
                .buttonStyle(.borderless)
            }
        }
    }

    private var summary: String {
        let exerciseCount = workout.exercises.count
        let setCount = workout.totalSetCount
        let volume = WeightFormat.string(workout.totalVolume)
        return L("\(exerciseCount) hareket · \(setCount) set · \(volume) kg hacim", "\(exerciseCount) exercises · \(setCount) sets · \(volume) kg volume")
    }
}
