import Foundation
import SwiftData
enum DemoSeed {
    static func run(_ container: ModelContainer) {
        guard CommandLine.arguments.contains("-demoSeed") else { return }
        let c = ModelContext(container)
        MuscleOperations.seedBuiltInsIfNeeded(in: c)
        let today = DateHelpers.startOfDay(.now)
        for i in stride(from: 40, through: 0, by: -1) {
            let date = DateHelpers.addingDays(-i * 4, to: today)
            let p = Double(40 - i)
            func w(_ base: Double, _ step: Double) -> String { String(((base + step * p + (i % 3 == 0 ? -step * 5 : 0)) * 2).rounded() / 2) }
            let curl = DraftExercise(name: "Dumbbell Curl", sets: [
                DraftSet(weightText: w(10, 0.12), repsText: "12"),
                DraftSet(weightText: w(12, 0.12), repsText: "9"),
                DraftSet(weightText: w(11, 0.10), repsText: "8")])
            let push = DraftExercise(name: "Triceps Pushdown", sets: [
                DraftSet(weightText: w(25, 0.3), repsText: "14"),
                DraftSet(weightText: w(30, 0.3), repsText: i % 4 == 0 ? "9" : "12")])
            WorkoutOperations.createWorkout(title: "Kol", on: date, exercises: [curl, push], in: c)
            DayOperations.updateJournal(on: date, note: "", bodyWeight: 78 + p * 0.05 + (i % 2 == 0 ? 0.4 : 0), in: c)
        }
        for (e, g) in [("Dumbbell Curl", "Biceps"), ("Triceps Pushdown", "Triceps")] {
            if let d = LibraryOperations.find(named: e, in: c), let m = MuscleOperations.find(named: g, in: c) {
                MuscleOperations.setGroups([m], for: d, in: c)
            }
        }
        try! c.save()
    }
}
