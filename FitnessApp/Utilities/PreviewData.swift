import Foundation
import SwiftData

/// Xcode Canvas önizlemeleri için bellek içi, örnek verili container.
@MainActor
enum PreviewData {
    static let container: ModelContainer = {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        do {
            let container = try ModelContainer(
                for: WorkoutDay.self, ExerciseEntry.self, SetEntry.self, ExerciseDefinition.self, ProgressPhoto.self, MuscleGroup.self,
                MeasurementType.self, MeasurementEntry.self,
                configurations: configuration
            )
            seed(into: container.mainContext)
            return container
        } catch {
            fatalError("Önizleme container'ı oluşturulamadı: \(error)")
        }
    }()

    static func seed(into context: ModelContext) {
        let today = DateHelpers.startOfDay(.now)

        let bench = DraftExercise(name: "Bench Press", sets: [
            DraftSet(weightText: "80", repsText: "8"),
            DraftSet(weightText: "80", repsText: "8"),
            DraftSet(weightText: "82,5", repsText: "6")
        ])
        let ohp = DraftExercise(name: "Overhead Press", sets: [
            DraftSet(weightText: "45", repsText: "10"),
            DraftSet(weightText: "45", repsText: "9")
        ])
        WorkoutOperations.createWorkout(title: "Push Day", on: today, exercises: [bench, ohp], in: context)

        let row = DraftExercise(name: "Barbell Row", sets: [
            DraftSet(weightText: "70", repsText: "10"),
            DraftSet(weightText: "70", repsText: "10")
        ])
        let pullUp = DraftExercise(name: "Pull Up", sets: [
            DraftSet(weightText: "", repsText: "12"),
            DraftSet(weightText: "", repsText: "10")
        ])
        WorkoutOperations.createWorkout(
            title: "Pull Day",
            on: DateHelpers.addingDays(-2, to: today),
            exercises: [row, pullUp],
            in: context
        )
    }
}
