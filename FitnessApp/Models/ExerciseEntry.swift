import Foundation
import SwiftData

/// Bir antrenman günü içindeki tek bir hareket (örn. Bench Press).
@Model
final class ExerciseEntry {
    var id: UUID = UUID()

    /// Kayıt anındaki ad. Kütüphanede yeniden adlandırma yapılırsa bu da güncellenir.
    var name: String = ""
    var orderIndex: Int = 0

    /// Ters ilişki (`WorkoutDay.exercises`).
    var workoutDay: WorkoutDay?

    /// Hareket kütüphanesindeki karşılığı (`ExerciseDefinition.entries`).
    var definition: ExerciseDefinition?

    @Relationship(deleteRule: .cascade, inverse: \SetEntry.exercise)
    var sets: [SetEntry] = []

    init(name: String, orderIndex: Int) {
        self.id = UUID()
        self.name = name
        self.orderIndex = orderIndex
    }
}

extension ExerciseEntry {
    var sortedSets: [SetEntry] {
        sets.sorted { $0.setNumber < $1.setNumber }
    }

    var volume: Double {
        sets.reduce(0) { $0 + $1.weight * Double($1.reps) }
    }
}
