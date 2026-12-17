import Foundation
import SwiftData

/// Bölge durumu: bir bölgenin en son ne zaman çalışıldığı.
struct RegionStatus: Identifiable {
    let group: MuscleGroup
    let lastDate: Date?
    let lastExerciseNames: [String]

    var id: PersistentIdentifier { group.persistentModelID }

    /// Son çalışmadan bu yana geçen gün (hiç çalışılmadıysa nil).
    var daysSince: Int? { lastDate.map { DateHelpers.daysAgo($0) } }
}

/// Hedef bölge işlemleri.
enum MuscleOperations {

    // MARK: - Hazır bölgeler

    /// Hazır bölgeleri ekler; zaten varsa dokunmaz.
    static func seedBuiltInsIfNeeded(in context: ModelContext) {
        let existing = (try? context.fetch(FetchDescriptor<MuscleGroup>())) ?? []
        let existingKeys = Set(existing.map(\.normalizedName))
        var inserted = false
        for (index, name) in MuscleGroup.builtInNames.enumerated() {
            let key = ExerciseDefinition.normalize(name)
            guard !existingKeys.contains(key) else { continue }
            context.insert(MuscleGroup(name: name, isBuiltIn: true, sortOrder: index))
            inserted = true
        }
        if inserted {
            WorkoutOperations.save(context)
        }
    }

    // MARK: - Bulma / oluşturma

    static func find(named name: String, in context: ModelContext) -> MuscleGroup? {
        let key = ExerciseDefinition.normalize(name)
        guard !key.isEmpty else { return nil }
        var descriptor = FetchDescriptor<MuscleGroup>(
            predicate: #Predicate<MuscleGroup> { group in
                group.normalizedName == key
            }
        )
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor))?.first
    }

    /// Kullanıcının eklediği yeni bölge (aynı adda varsa onu döndürür).
    static func findOrCreate(named name: String, in context: ModelContext) -> MuscleGroup? {
        let clean = name.trimmed
        guard !clean.isEmpty else { return nil }
        if let existing = find(named: clean, in: context) {
            return existing
        }
        let all = (try? context.fetch(FetchDescriptor<MuscleGroup>())) ?? []
        let nextOrder = (all.map(\.sortOrder).max() ?? 0) + 1
        let group = MuscleGroup(name: clean, isBuiltIn: false, sortOrder: nextOrder)
        context.insert(group)
        return group
    }

    /// Hareketin hedef bölgelerini verilen listeyle değiştirir.
    static func setGroups(_ groups: [MuscleGroup], for definition: ExerciseDefinition, in context: ModelContext) {
        definition.muscleGroups = groups
        WorkoutOperations.save(context)
    }

    /// Kullanıcının eklediği bir bölgeyi siler (hareketlerden bağlantısı kalkar).
    static func delete(_ group: MuscleGroup, in context: ModelContext) {
        context.delete(group)
        WorkoutOperations.save(context)
    }

    // MARK: - Durum

    /// Bölgeler: en uzun süredir çalışılmayan üstte. Hiç çalışılmamış bölgeler en sonda.
    static func statuses(for groups: [MuscleGroup]) -> [RegionStatus] {
        let statuses = groups.map { group in
            let last = group.lastWorked
            return RegionStatus(group: group, lastDate: last?.date, lastExerciseNames: last?.exerciseNames ?? [])
        }
        return statuses.sorted { lhs, rhs in
            switch (lhs.lastDate, rhs.lastDate) {
            case let (l?, r?): return l == r ? lhs.group.sortOrder < rhs.group.sortOrder : l < r
            case (.some, .none): return true
            case (.none, .some): return false
            case (.none, .none): return lhs.group.sortOrder < rhs.group.sortOrder
            }
        }
    }

    /// Eşik gününü geçmiş (ama en az bir kez çalışılmış) bölgeler.
    static func overdue(_ statuses: [RegionStatus], threshold: Int) -> [RegionStatus] {
        statuses.filter { ($0.daysSince ?? 0) >= threshold }
    }
}
