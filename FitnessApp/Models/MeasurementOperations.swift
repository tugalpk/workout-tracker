import Foundation
import SwiftData

/// Vücut ölçüsü işlemleri.
enum MeasurementOperations {
    private static let seededKey = "measurements.didSeedBuiltIns"

    /// Geçerli ölçü aralığı (cm).
    static let validRange: ClosedRange<Double> = 1...300

    // MARK: - Ölçü türleri

    /// Hazır ölçüleri yalnızca bir kez ekler; kullanıcının sildiği ölçü geri gelmez.
    static func seedBuiltInsIfNeeded(in context: ModelContext) {
        guard !UserDefaults.standard.bool(forKey: seededKey) else { return }
        for (index, name) in MeasurementType.builtInNames.enumerated() where find(named: name, in: context) == nil {
            context.insert(MeasurementType(name: name, isBuiltIn: true, sortOrder: index))
        }
        WorkoutOperations.save(context)
        UserDefaults.standard.set(true, forKey: seededKey)
    }

    static func find(named name: String, in context: ModelContext) -> MeasurementType? {
        let key = ExerciseDefinition.normalize(name)
        guard !key.isEmpty else { return nil }
        let all = (try? context.fetch(FetchDescriptor<MeasurementType>())) ?? []
        // Hazır ölçüler ekranda çevrilmiş adıyla da bulunabilsin.
        return all.first { $0.normalizedName == key || ExerciseDefinition.normalize($0.displayName) == key }
    }

    /// Yeni ölçü ekler; aynı adda ölçü varsa onu döndürür.
    @discardableResult
    static func findOrCreate(named name: String, in context: ModelContext) -> MeasurementType? {
        let clean = name.trimmed
        guard !clean.isEmpty else { return nil }
        if let existing = find(named: clean, in: context) { return existing }
        let all = (try? context.fetch(FetchDescriptor<MeasurementType>())) ?? []
        let type = MeasurementType(name: clean, sortOrder: (all.map(\.sortOrder).max() ?? -1) + 1)
        context.insert(type)
        WorkoutOperations.save(context)
        return type
    }

    /// - Returns: Ad boşsa ya da başka bir ölçüde kullanılıyorsa `false`.
    static func rename(_ type: MeasurementType, to newName: String, in context: ModelContext) -> Bool {
        let clean = newName.trimmed
        guard !clean.isEmpty else { return false }
        guard clean != type.displayName else { return true }
        if let other = find(named: clean, in: context), other.persistentModelID != type.persistentModelID {
            return false
        }
        type.name = clean
        type.normalizedName = ExerciseDefinition.normalize(clean)
        type.isBuiltIn = false
        WorkoutOperations.save(context)
        return true
    }

    static func setGroups(_ groups: [MuscleGroup], for type: MeasurementType, in context: ModelContext) {
        type.muscleGroups = groups
        WorkoutOperations.save(context)
    }

    /// Ölçüyü tüm kayıtlarıyla siler.
    static func delete(_ type: MeasurementType, in context: ModelContext) {
        for entry in Array(type.entries) {
            remove(entry, in: context)
        }
        context.delete(type)
        WorkoutOperations.save(context)
    }

    // MARK: - Değerler

    /// Günün değerini yazar; `nil` o günün kaydını siler.
    static func setValue(_ value: Double?, for type: MeasurementType, on date: Date, in context: ModelContext) {
        let existing = type.entry(on: date)
        guard existing?.value != value else { return }

        if let value {
            if let existing {
                existing.value = value
            } else {
                let day = DayOperations.findOrCreateDay(on: date, in: context)
                let entry = MeasurementEntry(value: value)
                context.insert(entry)
                day.measurements.append(entry)
                type.entries.append(entry)
            }
        } else if let existing {
            remove(existing, in: context)
        }
        WorkoutOperations.save(context)
    }

    static func delete(_ entry: MeasurementEntry, in context: ModelContext) {
        remove(entry, in: context)
        WorkoutOperations.save(context)
    }

    private static func remove(_ entry: MeasurementEntry, in context: ModelContext) {
        let day = entry.day
        day?.measurements.removeAll { $0.persistentModelID == entry.persistentModelID }
        entry.kind?.entries.removeAll { $0.persistentModelID == entry.persistentModelID }
        context.delete(entry)
        if let day { DayOperations.removeIfEmpty(day, in: context) }
    }
}
