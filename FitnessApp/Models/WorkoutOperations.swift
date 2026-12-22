import Foundation
import SwiftData

/// Tüm SwiftData yazma işlemleri tek yerde toplanır.
/// Görünümler doğrudan model ilişkilerini değiştirmek yerine bu fonksiyonları çağırır.
enum WorkoutOperations {

    // MARK: - Okuma

    /// Verilen güne ait antrenmanı (varsa) getirir. Bir güne tek kayıt kuralı burada korunur.
    static func workout(on date: Date, in context: ModelContext) -> WorkoutDay? {
        let start = DateHelpers.startOfDay(date)
        let end = DateHelpers.addingDays(1, to: start)
        var descriptor = FetchDescriptor<WorkoutDay>(
            predicate: #Predicate<WorkoutDay> { day in
                day.date >= start && day.date < end
            }
        )
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor))?.first
    }

    // MARK: - Oluşturma

    /// Yeni antrenman oluşturur. O gün için zaten kayıt varsa yeni hareketleri mevcut kayda ekler.
    /// - Returns: Bu kayıtla kırılan rekorlar.
    @discardableResult
    static func createWorkout(
        title: String,
        on date: Date,
        exercises drafts: [DraftExercise],
        in context: ModelContext
    ) -> [ExerciseRecords] {
        let cleanTitle = title.trimmed
        let day: WorkoutDay

        if let existing = workout(on: date, in: context) {
            day = existing
            if !cleanTitle.isEmpty { existing.title = cleanTitle }
        } else {
            day = WorkoutDay(date: date, title: cleanTitle)
            context.insert(day)
        }

        var records: [ExerciseRecords] = []
        for draft in drafts where !draft.trimmedName.isEmpty {
            records += addExercise(from: draft, to: day, in: context)
        }

        save(context)
        return records
    }

    /// - Returns: Eklenen setlerle kırılan rekorlar.
    @discardableResult
    static func addExercise(from draft: DraftExercise, to day: WorkoutDay, in context: ModelContext) -> [ExerciseRecords] {
        let nextIndex = (day.exercises.map(\.orderIndex).max() ?? -1) + 1
        let definition = LibraryOperations.findOrCreate(named: draft.trimmedName, in: context)
        let baseline = RecordOperations.baseline(for: definition)
        let exercise = ExerciseEntry(name: definition.name, orderIndex: nextIndex)
        context.insert(exercise)
        day.exercises.append(exercise)
        exercise.definition = definition

        let values = draft.validSets.map { (weight: $0.parsedWeight ?? 0, reps: $0.parsedReps ?? 0) }
        for (offset, value) in values.enumerated() {
            let setEntry = SetEntry(setNumber: offset + 1, weight: value.weight, reps: value.reps)
            context.insert(setEntry)
            exercise.sets.append(setEntry)
        }

        let records = RecordOperations.records(adding: values, to: baseline)
        return RecordOperations.grouped(records, exerciseName: definition.name)
    }

    /// - Returns: Bu setle kırılan rekorlar.
    @discardableResult
    static func addSet(to exercise: ExerciseEntry, weight: Double, reps: Int, in context: ModelContext) -> [ExerciseRecords] {
        let definition = LibraryOperations.definition(for: exercise, in: context)
        let baseline = RecordOperations.baseline(for: definition)
        let nextNumber = (exercise.sets.map(\.setNumber).max() ?? 0) + 1
        let setEntry = SetEntry(setNumber: nextNumber, weight: weight, reps: reps)
        context.insert(setEntry)
        exercise.sets.append(setEntry)
        save(context)

        let records = RecordOperations.records(adding: [(weight: weight, reps: reps)], to: baseline)
        return RecordOperations.grouped(records, exerciseName: exercise.name)
    }

    /// Kayıtlı bir setin değerlerini değiştirir.
    /// - Returns: Yeni değerle kırılan rekorlar. Hareketin tek setini düzeltmek rekor sayılmaz.
    @discardableResult
    static func update(_ setEntry: SetEntry, weight: Double, reps: Int, in context: ModelContext) -> [ExerciseRecords] {
        let exercise = setEntry.exercise
        // Setin eski değeri de tabana girer: ağırlığı değişmeyen set yeniden rekor sayılmasın.
        var baseline = RecordOperations.baseline(for: exercise?.definition, excluding: setEntry)
        baseline?.include(weight: setEntry.weight, reps: setEntry.reps)

        setEntry.weight = weight
        setEntry.reps = reps
        save(context)

        guard let baseline else { return [] }
        let records = RecordOperations.records(adding: [(weight: weight, reps: reps)], to: baseline)
        return RecordOperations.grouped(records, exerciseName: exercise?.name ?? "")
    }

    // MARK: - Silme

    static func delete(_ setEntry: SetEntry, in context: ModelContext) {
        let parent = setEntry.exercise
        parent?.sets.removeAll { $0.persistentModelID == setEntry.persistentModelID }
        context.delete(setEntry)
        if let parent { renumberSets(of: parent) }
        save(context)
    }

    static func delete(_ exercise: ExerciseEntry, in context: ModelContext) {
        let parent = exercise.workoutDay
        parent?.exercises.removeAll { $0.persistentModelID == exercise.persistentModelID }
        context.delete(exercise)
        if let parent { reindexExercises(of: parent) }
        save(context)
    }

    /// Günün antrenmanını (başlık + hareketler + setler) siler.
    /// Aynı güne ait günlük notu, kilo ve fotoğraflar korunur; gün tamamen boşaldıysa kayıt kalkar.
    static func deleteWorkout(of day: WorkoutDay, in context: ModelContext) {
        for exercise in Array(day.exercises) {
            day.exercises.removeAll { $0.persistentModelID == exercise.persistentModelID }
            context.delete(exercise)
        }
        day.title = ""
        DayOperations.removeIfEmpty(day, in: context)
        save(context)
    }

    // MARK: - Yardımcılar

    static func renumberSets(of exercise: ExerciseEntry) {
        for (index, setEntry) in exercise.sortedSets.enumerated() {
            setEntry.setNumber = index + 1
        }
    }

    static func reindexExercises(of day: WorkoutDay) {
        for (index, exercise) in day.sortedExercises.enumerated() {
            exercise.orderIndex = index
        }
    }

    static func save(_ context: ModelContext) {
        do {
            try context.save()
        } catch {
            print("SwiftData kaydetme hatası: \(error)")
        }
    }
}
