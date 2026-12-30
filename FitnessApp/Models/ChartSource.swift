import Foundation
import SwiftData

/// Grafiği çizilebilen veri: vücut ağırlığı, bir ölçü, bir bölge ya da bir hareket.
enum ChartSource: Identifiable {
    case bodyWeight
    case measurement(MeasurementType)
    case muscle(MuscleGroup)
    case exercise(ExerciseDefinition)

    var id: String {
        switch self {
        case .bodyWeight: return "bodyWeight"
        case .measurement(let type): return "measurement-\(type.id.uuidString)"
        case .muscle(let group): return "muscle-\(group.id.uuidString)"
        case .exercise(let definition): return "exercise-\(definition.id.uuidString)"
        }
    }

    var title: String {
        switch self {
        case .bodyWeight: return L("Vücut ağırlığı", "Body weight")
        case .measurement(let type): return L("\(type.displayName) ölçüsü", "\(type.displayName) size")
        case .muscle(let group): return group.displayName
        case .exercise(let definition): return definition.name
        }
    }

    var unit: String {
        if case .measurement = self { return MeasurementType.unit }
        return "kg"
    }

    /// Set seçimi ve hacim/ağırlık seçimi yalnızca antrenman verisine uygulanır.
    var isTraining: Bool {
        switch self {
        case .bodyWeight, .measurement: return false
        case .muscle, .exercise: return true
        }
    }

    /// Antrenman verisinin setleri; ölçü ve vücut ağırlığında boştur.
    var samples: [SetSample] {
        switch self {
        case .bodyWeight, .measurement: return []
        case .muscle(let group): return group.exercises.flatMap(Self.samples(of:))
        case .exercise(let definition): return Self.samples(of: definition)
        }
    }

    /// Ölçü ve vücut ağırlığı noktaları, eskiden yeniye; antrenman verisinde boştur.
    func recordedPoints(days: [WorkoutDay]) -> [ChartPoint] {
        switch self {
        case .bodyWeight:
            return days
                .compactMap { day in day.bodyWeight.map { ChartPoint(date: day.date, value: $0) } }
                .sorted { $0.date < $1.date }
        case .measurement(let type):
            return type.sortedEntries.compactMap { entry in
                entry.day.map { ChartPoint(date: $0.date, value: entry.value) }
            }
        case .muscle, .exercise:
            return []
        }
    }

    private static func samples(of definition: ExerciseDefinition) -> [SetSample] {
        definition.entries.flatMap { entry -> [SetSample] in
            guard let date = entry.workoutDay?.date else { return [] }
            return entry.sets.map {
                SetSample(date: date, setNumber: $0.setNumber, weight: $0.weight, reps: $0.reps)
            }
        }
    }
}
