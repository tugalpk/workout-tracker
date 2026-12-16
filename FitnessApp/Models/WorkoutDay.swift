import Foundation
import SwiftData

/// Tarih merkezli kök kayıt: bir takvim günü = bir `WorkoutDay`.
///
/// İleride aynı güne ait Günlük (`journalNote`) ve Gelişim Fotoğrafları (`photoIdentifiers`)
/// da bu kayıt üzerinden bağlanacak; böylece sekmeler arası geçişte tek anahtar `date` olur.
@Model
final class WorkoutDay {
    var id: UUID = UUID()

    /// Her zaman gün başlangıcına (00:00, yerel saat) normalize edilir.
    var date: Date = Date.now

    var title: String = ""

    /// Faz 2 – Journal sekmesi için hazır alan.
    var journalNote: String = ""

    /// Faz 3 – Photo Library için hazır alan (ör. PHAsset localIdentifier listesi).
    var photoIdentifiers: [String] = []

    @Relationship(deleteRule: .cascade, inverse: \ExerciseEntry.workoutDay)
    var exercises: [ExerciseEntry] = []

    init(
        date: Date,
        title: String,
        journalNote: String = "",
        photoIdentifiers: [String] = []
    ) {
        self.id = UUID()
        self.date = DateHelpers.startOfDay(date)
        self.title = title
        self.journalNote = journalNote
        self.photoIdentifiers = photoIdentifiers
    }
}

extension WorkoutDay {
    /// SwiftData ilişki dizileri sırasızdır; görüntüleme her zaman `orderIndex` ile yapılır.
    var sortedExercises: [ExerciseEntry] {
        exercises.sorted { $0.orderIndex < $1.orderIndex }
    }

    var totalSetCount: Int {
        exercises.reduce(0) { $0 + $1.sets.count }
    }

    /// Toplam hacim (kg × tekrar).
    var totalVolume: Double {
        exercises.reduce(0) { $0 + $1.volume }
    }
}
