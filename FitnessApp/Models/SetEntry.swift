import Foundation
import SwiftData

/// Bir hareketin tek bir seti (örn. Set 1: 80 kg x 8 tekrar).
@Model
final class SetEntry {
    var id: UUID = UUID()
    var setNumber: Int = 1
    var weight: Double = 0
    var reps: Int = 0
    var isCompleted: Bool = false

    /// Ters ilişki (`ExerciseEntry.sets`).
    var exercise: ExerciseEntry?

    init(setNumber: Int, weight: Double, reps: Int, isCompleted: Bool = false) {
        self.id = UUID()
        self.setNumber = setNumber
        self.weight = weight
        self.reps = reps
        self.isCompleted = isCompleted
    }
}

extension SetEntry {
    /// Set hacmi: ağırlık × tekrar (kg).
    var volume: Double { weight * Double(reps) }
}
