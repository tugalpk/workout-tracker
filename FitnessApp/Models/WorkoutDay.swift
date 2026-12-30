import Foundation
import SwiftData

/// Tarih merkezli kök kayıt: bir takvim günü = bir `WorkoutDay`.
///
/// Aynı güne ait antrenman, günlük notu, vücut ağırlığı ve gelişim fotoğrafları bu kayıtta
/// birleşir. Bir gün yalnızca not, yalnızca kilo ya da yalnızca fotoğraf içerebilir;
/// antrenman olup olmadığı `hasWorkout` ile anlaşılır.
@Model
final class WorkoutDay {
    var id: UUID = UUID()

    /// Her zaman gün başlangıcına (00:00, yerel saat) normalize edilir.
    var date: Date = Date.now

    /// Antrenman başlığı. Boşsa o gün antrenman yok demektir.
    var title: String = ""

    /// Journal – serbest günlük notu.
    var journalNote: String = ""

    /// Journal – o günün vücut ağırlığı (kg). Girilmediyse nil.
    var bodyWeight: Double?

    /// v1.0'dan kalan alan; fotoğraflar artık `photos` ilişkisinde tutuluyor.
    var photoIdentifiers: [String] = []

    @Relationship(deleteRule: .cascade, inverse: \ExerciseEntry.workoutDay)
    var exercises: [ExerciseEntry] = []

    @Relationship(deleteRule: .cascade, inverse: \ProgressPhoto.day)
    var photos: [ProgressPhoto] = []

    @Relationship(deleteRule: .cascade, inverse: \MeasurementEntry.day)
    var measurements: [MeasurementEntry] = []

    init(
        date: Date,
        title: String = "",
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

    var sortedPhotos: [ProgressPhoto] {
        photos.sorted { $0.createdAt < $1.createdAt }
    }

    var totalSetCount: Int {
        exercises.reduce(0) { $0 + $1.sets.count }
    }

    /// Toplam hacim (kg × tekrar).
    var totalVolume: Double {
        exercises.reduce(0) { $0 + $1.volume }
    }

    var hasWorkout: Bool {
        !title.trimmed.isEmpty || !exercises.isEmpty
    }

    var hasJournal: Bool {
        !journalNote.trimmed.isEmpty || bodyWeight != nil || !measurements.isEmpty
    }

    var hasPhotos: Bool {
        !photos.isEmpty
    }

    /// Hiçbir içerik kalmadıysa kayıt silinebilir.
    var isEmptyRecord: Bool {
        !hasWorkout && !hasJournal && !hasPhotos
    }
}
