import Foundation
import SwiftData

/// Takip edilen bir vücut ölçüsü (Biceps, Bel…). Hazır ölçüler ilk açılışta eklenir;
/// kullanıcı kendi ölçülerini ekleyebilir ve istemediklerini silebilir.
@Model
final class MeasurementType {
    var id: UUID = UUID()
    var name: String = ""
    var normalizedName: String = ""

    /// Bir kez yazılan, her gün ölçünün altında soluk görünen not (ör. "antrenmandan sonra").
    var note: String = ""

    var isBuiltIn: Bool = false
    var sortOrder: Int = 0

    @Relationship(deleteRule: .cascade, inverse: \MeasurementEntry.kind)
    var entries: [MeasurementEntry] = []

    /// Ölçüyle birlikte grafiği çizilecek bölgeler (ters ilişki: `MuscleGroup.measurementTypes`).
    var muscleGroups: [MuscleGroup] = []

    init(name: String, isBuiltIn: Bool = false, sortOrder: Int = 0) {
        self.id = UUID()
        self.name = name
        self.normalizedName = ExerciseDefinition.normalize(name)
        self.isBuiltIn = isBuiltIn
        self.sortOrder = sortOrder
    }

    static let unit = "cm"
    static let builtInNames = ["Biceps", "Bel", "Göğüs", "Üst bacak", "Kalça"]
    static let builtInEnglishNames = ["Biceps", "Waist", "Chest", "Thigh", "Hips"]

    /// Hazır ölçüler seçili dile çevrilir, kullanıcının eklediği ya da yeniden adlandırdığı aynen kalır.
    var displayName: String {
        guard isBuiltIn,
              let index = Self.builtInNames.firstIndex(where: { ExerciseDefinition.normalize($0) == normalizedName })
        else { return name }
        return L(Self.builtInNames[index], Self.builtInEnglishNames[index])
    }
}

/// Bir ölçünün belirli bir gündeki değeri (cm). Her ölçünün günde en fazla bir değeri olur.
@Model
final class MeasurementEntry {
    var id: UUID = UUID()
    var value: Double = 0

    /// Ters ilişki (`MeasurementType.entries`).
    var kind: MeasurementType?

    /// Ters ilişki (`WorkoutDay.measurements`).
    var day: WorkoutDay?

    init(value: Double) {
        self.id = UUID()
        self.value = value
    }
}

extension MeasurementType {
    /// Bir güne bağlı kayıtlar, eskiden yeniye.
    var sortedEntries: [MeasurementEntry] {
        entries
            .filter { $0.day != nil }
            .sorted { ($0.day?.date ?? .distantPast) < ($1.day?.date ?? .distantPast) }
    }

    func entry(on date: Date) -> MeasurementEntry? {
        entries.first { entry in
            entry.day.map { DateHelpers.isSameDay($0.date, date) } ?? false
        }
    }

    /// Verilen günden önceki son kayıt.
    func latestEntry(before date: Date) -> MeasurementEntry? {
        let dayStart = DateHelpers.startOfDay(date)
        return sortedEntries.last { ($0.day?.date ?? .distantFuture) < dayStart }
    }

    var sortedMuscleGroups: [MuscleGroup] {
        muscleGroups.sorted { $0.sortOrder == $1.sortOrder ? $0.name < $1.name : $0.sortOrder < $1.sortOrder }
    }
}
