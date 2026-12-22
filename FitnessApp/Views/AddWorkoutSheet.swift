import SwiftUI
import SwiftData

/// Seçili güne yeni antrenman başlatma ekranı:
/// başlık (hazır şablonlarla) + bir veya daha fazla hareket + setleri.
struct AddWorkoutSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let date: Date

    @Query(sort: \WorkoutDay.date, order: .reverse) private var allWorkouts: [WorkoutDay]

    @State private var title = ""
    @State private var exercises: [DraftExercise] = [DraftExercise()]
    @FocusState private var focusedField: FormField?

    private let templates = ["Push Day", "Pull Day", "Leg Day", "Upper Body", "Lower Body", "Full Body"]

    private var canSave: Bool { !title.trimmed.isEmpty }

    /// Bu günden önceki, farklı başlıklı son antrenmanlar (en fazla 6).
    private var recentWorkouts: [WorkoutDay] {
        let dayStart = DateHelpers.startOfDay(date)
        var seenTitles = Set<String>()
        var result: [WorkoutDay] = []
        for workout in allWorkouts where workout.date < dayStart && !workout.exercises.isEmpty {
            let key = ExerciseDefinition.normalize(workout.title)
            guard !seenTitles.contains(key) else { continue }
            seenTitles.insert(key)
            result.append(workout)
            if result.count == 6 { break }
        }
        return result
    }

    /// Kullanıcı henüz hiçbir hareket girmediyse "tekrarla" önerileri gösterilir.
    private var showsRepeatSection: Bool {
        !recentWorkouts.isEmpty && exercises.allSatisfy(\.isPristine)
    }

    var body: some View {
        NavigationStack {
            Form {
                titleSection

                if showsRepeatSection {
                    repeatSection
                }

                ForEach($exercises) { $exercise in
                    DraftExerciseSection(
                        exercise: $exercise,
                        headerTitle: L("Hareket \(index(of: exercise.id) + 1)", "Exercise \(index(of: exercise.id) + 1)"),
                        referenceDate: date,
                        focus: $focusedField,
                        canRemove: exercises.count > 1,
                        onRemove: { removeExercise(id: exercise.id) }
                    )
                }

                Section {
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            exercises.append(DraftExercise())
                        }
                    } label: {
                        Label(L("Hareket Ekle", "Add Exercise"), systemImage: "plus")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                    }
                } footer: {
                    Text(L("Soluk sayılar öneridir. Tekrarı girip ağırlığı boş bırakırsan önerilen ağırlık, öneri yoksa 0 kg (vücut ağırlığı) kaydedilir. Adı boş hareketler ve tekrarı girilmemiş setler kaydedilmez.", "Dimmed numbers are suggestions. If you enter reps and leave weight empty, the suggested weight is logged, or 0 kg (bodyweight) if there is none. Exercises without a name and sets without reps aren't saved."))
                }
                .listRowBackground(Theme.card)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(L("Yeni Antrenman", "New Workout"))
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

    private var titleSection: some View {
        Section {
            TextField(L("Antrenman adı (örn. Push Day)", "Workout name (e.g. Push Day)"), text: $title)
                .font(.headline)
                .textInputAutocapitalization(.words)
                .focused($focusedField, equals: .title)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(templates, id: \.self) { template in
                        Button {
                            title = template
                        } label: {
                            Text(template)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(title == template ? Theme.onAccent : Theme.textSecondary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(title == template ? Theme.accent : Theme.background))
                                .overlay(Capsule().strokeBorder(Theme.border, lineWidth: 1))
                        }
                        .buttonStyle(.borderless)
                    }
                }
                .padding(.vertical, 2)
            }
        } header: {
            Text(DateHelpers.longDayTitle(date))
                .textCase(nil)
        }
        .listRowBackground(Theme.card)
    }

    private var repeatSection: some View {
        Section {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(recentWorkouts) { workout in
                        Button {
                            withAnimation(.snappy(duration: 0.25)) {
                                loadTemplate(from: workout)
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(workout.title.isEmpty ? L("Antrenman", "Workout") : workout.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                    .lineLimit(1)
                                Text(L("\(DateHelpers.shortDate(workout.date)) · \(workout.exercises.count) hareket", "\(DateHelpers.shortDate(workout.date)) · \(workout.exercises.count) exercises"))
                                    .font(.caption)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .frame(minWidth: 120, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Theme.background)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(Theme.border, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.borderless)
                    }
                }
                .padding(.vertical, 2)
            }
        } header: {
            Text(L("Önceki antrenmanı tekrarla", "Repeat a previous workout")).textCase(nil)
        } footer: {
            Text(L("Hareketler ve son setlerin kopyalanır; kaydetmeden önce değiştirebilirsin.", "Exercises and your last sets are copied; you can edit them before saving."))
        }
        .listRowBackground(Theme.card)
    }

    /// Geçmiş bir antrenmanın başlığını, hareketlerini ve setlerini taslak olarak yükler.
    private func loadTemplate(from workout: WorkoutDay) {
        title = workout.title
        let drafts = workout.sortedExercises.map { entry -> DraftExercise in
            var sets = entry.sortedSets.map {
                DraftSet(weightText: WeightFormat.string($0.weight), repsText: String($0.reps))
            }
            if sets.isEmpty { sets = [DraftSet()] }
            return DraftExercise(
                name: entry.name,
                sets: sets,
                previousSummary: LibraryOperations.summary(of: entry),
                suggestion: entry.definition?.setSuggestion
            )
        }
        exercises = drafts.isEmpty ? [DraftExercise()] : drafts
    }

    private func index(of id: UUID) -> Int {
        exercises.firstIndex { $0.id == id } ?? 0
    }

    private func removeExercise(id: UUID) {
        withAnimation(.snappy(duration: 0.2)) {
            exercises.removeAll { $0.id == id }
        }
    }

    private func save() {
        let records = WorkoutOperations.createWorkout(
            title: title,
            on: date,
            exercises: exercises,
            in: modelContext
        )
        RecordCenter.shared.announce(records)
        dismiss()
    }
}

#Preview {
    AddWorkoutSheet(date: .now)
        .modelContainer(PreviewData.container)
}
