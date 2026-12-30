import Foundation
import SwiftData

/// Bir hareketin hedef bölgesi (Göğüs, Sırt, Biceps…).
/// Hazır bölgeler ilk açılışta eklenir; kullanıcı kendi bölgelerini de ekleyebilir.
/// Bir hareket birden fazla bölgeye bağlanabilir (ör. Bench Press → Göğüs + Triceps).
@Model
final class MuscleGroup {
    var id: UUID = UUID()
    var name: String = ""
    var normalizedName: String = ""
    var isBuiltIn: Bool = false
    var sortOrder: Int = 0

    @Relationship(deleteRule: .nullify, inverse: \ExerciseDefinition.muscleGroups)
    var exercises: [ExerciseDefinition] = []

    /// Bu bölgeye bağlanan vücut ölçüleri.
    @Relationship(deleteRule: .nullify, inverse: \MeasurementType.muscleGroups)
    var measurementTypes: [MeasurementType] = []

    init(name: String, isBuiltIn: Bool = false, sortOrder: Int = 0) {
        self.id = UUID()
        self.name = name
        self.normalizedName = ExerciseDefinition.normalize(name)
        self.isBuiltIn = isBuiltIn
        self.sortOrder = sortOrder
    }

    static let builtInNames = ["Göğüs", "Sırt", "Omuz", "Biceps", "Triceps", "Bacak", "Karın", "Ön kol"]
    static let builtInEnglishNames = ["Chest", "Back", "Shoulders", "Biceps", "Triceps", "Legs", "Abs", "Forearms"]

    /// Ekranda görünen ad: hazır bölgeler seçili dile çevrilir, kullanıcının eklediği bölgeler aynen kalır.
    var displayName: String {
        guard isBuiltIn,
              let index = Self.builtInNames.firstIndex(where: { ExerciseDefinition.normalize($0) == normalizedName })
        else { return name }
        return L(Self.builtInNames[index], Self.builtInEnglishNames[index])
    }
}

extension MuscleGroup {
    /// Bu bölgeye bağlı, en az bir kez yapılmış hareketler.
    var performedExercises: [ExerciseDefinition] {
        exercises.filter { $0.lastPerformedDate(onOrBefore: .now) != nil }
    }

    /// Bölgenin bugüne kadarki son çalışıldığı gün ve o gün yapılan hareket(ler).
    var lastWorked: (date: Date, exerciseNames: [String])? {
        let pairs = exercises.compactMap { definition -> (Date, String)? in
            guard let date = definition.lastPerformedDate(onOrBefore: .now) else { return nil }
            return (date, definition.name)
        }
        guard let latest = pairs.map(\.0).max() else { return nil }
        let names = pairs
            .filter { DateHelpers.isSameDay($0.0, latest) }
            .map(\.1)
            .sorted()
        return (latest, names)
    }

    /// Hareketler, en uzun süredir yapılmayandan en yakın zamanda yapılana.
    /// Hiç yapılmamış (bağlanmış ama kaydı olmayan) hareketler en sonda.
    var exercisesByStaleness: [ExerciseDefinition] {
        exercises.sorted { lhs, rhs in
            let l = lhs.lastPerformedDate(onOrBefore: .now)
            let r = rhs.lastPerformedDate(onOrBefore: .now)
            switch (l, r) {
            case let (l?, r?): return l == r ? lhs.name < rhs.name : l < r
            case (.some, .none): return true
            case (.none, .some): return false
            case (.none, .none): return lhs.name < rhs.name
            }
        }
    }
}
