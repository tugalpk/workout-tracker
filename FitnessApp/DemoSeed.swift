import Foundation
import SwiftData
enum DemoSeed {
    static func run(_ container: ModelContainer) {
        guard CommandLine.arguments.contains("-demoMeasure") else { return }
        let c = ModelContext(container)
        let days = (try? c.fetch(FetchDescriptor<WorkoutDay>(sortBy: [SortDescriptor(\.date)]))) ?? []
        precondition(days.count == 41, "eski veri yok: \(days.count)")
        precondition(days.allSatisfy { $0.exercises.count == 2 && $0.bodyWeight != nil })
        MeasurementOperations.seedBuiltInsIfNeeded(in: c)
        guard let b = MeasurementOperations.find(named: "Biceps", in: c), b.entries.isEmpty else { return }
        b.note = "Soğuk halde, antrenmandan önce"
        for (n, d) in days.enumerated() where n % 3 == 0 && n < 40 {
            MeasurementOperations.setValue(35 + Double(n) * 0.04 + (n % 2 == 0 ? 0.2 : 0), for: b, on: d.date, in: c)
        }
        MeasurementOperations.setGroups(["Biceps", "Triceps"].compactMap { MuscleOperations.find(named: $0, in: c) }, for: b, in: c)
    }
}
