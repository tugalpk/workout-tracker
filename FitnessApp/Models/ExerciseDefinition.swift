import Foundation
import SwiftData

/// Kullanıcının kendi oluşturduğu hareket kütüphanesindeki bir hareket (örn. "Bench Press").
///
/// Uygulama hazır hareketlerle gelmez: bir hareket ilk kez kaydedildiğinde burada oluşur,
/// sonraki antrenmanlarda aranıp seçilir. Aynı harekete ait tüm `ExerciseEntry` kayıtları
/// bu modele bağlanır; böylece hareket bazında geçmiş görüntülenebilir.
@Model
final class ExerciseDefinition {
    var id: UUID = UUID()
    var name: String = ""

    /// Büyük/küçük harf ve aksan duyarsız eşleştirme anahtarı ("bench  press" == "Bench Press").
    var normalizedName: String = ""

    var createdAt: Date = Date.now

    @Relationship(deleteRule: .nullify, inverse: \ExerciseEntry.definition)
    var entries: [ExerciseEntry] = []

    /// Hedef bölgeler (ters ilişki: `MuscleGroup.exercises`).
    var muscleGroups: [MuscleGroup] = []

    init(name: String) {
        self.id = UUID()
        self.name = name
        self.normalizedName = ExerciseDefinition.normalize(name)
        self.createdAt = .now
    }

    static func normalize(_ text: String) -> String {
        text.trimmed
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "tr_TR"))
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }
}

extension ExerciseDefinition {
    /// Bir antrenman gününe bağlı kayıtlar, en yeniden en eskiye.
    var sessions: [ExerciseEntry] {
        entries
            .filter { $0.workoutDay != nil }
            .sorted { ($0.workoutDay?.date ?? .distantPast) > ($1.workoutDay?.date ?? .distantPast) }
    }

    var lastPerformedDate: Date? {
        sessions.first?.workoutDay?.date
    }

    /// Verilen günün sonuna kadar yapılmış son seansın tarihi (ileri tarihli kayıtlar hariç).
    func lastPerformedDate(onOrBefore date: Date) -> Date? {
        let limit = DateHelpers.addingDays(1, to: DateHelpers.startOfDay(date))
        return sessions.first { ($0.workoutDay?.date ?? .distantFuture) < limit }?.workoutDay?.date
    }

    var sortedMuscleGroups: [MuscleGroup] {
        muscleGroups.sorted { $0.sortOrder == $1.sortOrder ? $0.name < $1.name : $0.sortOrder < $1.sortOrder }
    }

    var muscleGroupSummary: String? {
        let names = sortedMuscleGroups.map(\.displayName)
        return names.isEmpty ? nil : names.joined(separator: ", ")
    }

    /// Verilen günden ÖNCEKİ en son seans (aynı gün hariç). `date` nil ise en son seans.
    func latestSession(before date: Date?) -> ExerciseEntry? {
        guard let date else { return sessions.first }
        let dayStart = DateHelpers.startOfDay(date)
        return sessions.first { ($0.workoutDay?.date ?? .distantFuture) < dayStart }
    }

    /// En ağır set (eşitlikte daha çok tekrar).
    var bestSet: SetEntry? {
        sessions
            .flatMap(\.sets)
            .max { lhs, rhs in
                lhs.weight == rhs.weight ? lhs.reps < rhs.reps : lhs.weight < rhs.weight
            }
    }

    /// Yeni set için öneri: en yüksek ağırlık ve o ağırlıktaki en çok tekrar.
    var setSuggestion: SetSuggestion? {
        bestSet.map { SetSuggestion(weight: $0.weight, reps: $0.reps) }
    }

    /// Epley formülüyle tahmini 1 tekrar maksimum: ağırlık × (1 + tekrar / 30).
    var bestEstimatedOneRepMax: Double? {
        let values = sessions
            .flatMap(\.sets)
            .filter { $0.weight > 0 && $0.reps > 0 }
            .map { LibraryOperations.estimatedOneRepMax(weight: $0.weight, reps: $0.reps) }
        return values.max()
    }
}
