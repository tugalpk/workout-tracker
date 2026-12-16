import Foundation
import SwiftData

/// Hareket kütüphanesi (`ExerciseDefinition`) işlemleri.
enum LibraryOperations {

    // MARK: - Bulma / oluşturma

    static func find(named name: String, in context: ModelContext) -> ExerciseDefinition? {
        let key = ExerciseDefinition.normalize(name)
        guard !key.isEmpty else { return nil }
        var descriptor = FetchDescriptor<ExerciseDefinition>(
            predicate: #Predicate<ExerciseDefinition> { definition in
                definition.normalizedName == key
            }
        )
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor))?.first
    }

    /// Aynı ada (büyük/küçük harf duyarsız) sahip hareket varsa onu, yoksa yenisini döndürür.
    static func findOrCreate(named name: String, in context: ModelContext) -> ExerciseDefinition {
        if let existing = find(named: name, in: context) {
            return existing
        }
        let definition = ExerciseDefinition(name: name.trimmed)
        context.insert(definition)
        return definition
    }

    /// Kaydın kütüphane bağlantısını döndürür; yoksa adına göre bağlar.
    static func definition(for entry: ExerciseEntry, in context: ModelContext) -> ExerciseDefinition {
        if let definition = entry.definition {
            return definition
        }
        let definition = findOrCreate(named: entry.name, in: context)
        entry.definition = definition
        return definition
    }

    /// Hareket kaydını başka bir kütüphane hareketine taşır (ör. "Hareketi Değiştir").
    static func relink(_ entry: ExerciseEntry, toName name: String, in context: ModelContext) {
        let clean = name.trimmed
        guard !clean.isEmpty else { return }
        let definition = findOrCreate(named: clean, in: context)
        entry.name = definition.name
        entry.definition = definition
    }

    /// Önceki sürümden kalan, kütüphaneye bağlı olmayan kayıtları adlarına göre bağlar.
    /// Her açılışta çalışır; bağlanacak kayıt yoksa hiçbir şey yapmaz.
    static func linkOrphanEntries(in context: ModelContext) {
        let entries = (try? context.fetch(FetchDescriptor<ExerciseEntry>())) ?? []
        var changed = false
        for entry in entries where entry.definition == nil && !entry.name.trimmed.isEmpty {
            entry.definition = findOrCreate(named: entry.name, in: context)
            changed = true
        }
        if changed {
            WorkoutOperations.save(context)
        }
    }

    // MARK: - Yeniden adlandırma

    /// Hareketi ve tüm geçmiş kayıtlarını yeniden adlandırır.
    /// Yeni ad kütüphanede başka bir harekete denk geliyorsa ikisi birleştirilir.
    /// - Returns: Geçmişi artık taşıyan hareket.
    @discardableResult
    static func rename(_ definition: ExerciseDefinition, to newName: String, in context: ModelContext) -> ExerciseDefinition {
        let clean = newName.trimmed
        guard !clean.isEmpty else { return definition }

        let target: ExerciseDefinition
        if let other = find(named: clean, in: context),
           other.persistentModelID != definition.persistentModelID {
            // Birleştir: eski hareket boş kalır ve listelerde görünmez.
            for entry in Array(definition.entries) {
                entry.definition = other
            }
            target = other
        } else {
            target = definition
        }

        target.name = clean
        target.normalizedName = ExerciseDefinition.normalize(clean)
        for entry in target.entries {
            entry.name = clean
        }
        WorkoutOperations.save(context)
        return target
    }

    // MARK: - Geçmiş

    /// Ada göre, verilen günden önceki son seans.
    static func latestSession(forName name: String, before date: Date?, in context: ModelContext) -> ExerciseEntry? {
        find(named: name, in: context)?.latestSession(before: date)
    }

    /// Örn. "14 Ara · 80×8, 80×8, 82,5×6"
    static func summary(of entry: ExerciseEntry) -> String {
        let sets = entry.sortedSets
            .map { "\(WeightFormat.string($0.weight))×\($0.reps)" }
            .joined(separator: ", ")
        let dateText = entry.workoutDay?.date.formatted(.dateTime.day().month(.abbreviated)) ?? ""
        if sets.isEmpty { return dateText }
        return dateText.isEmpty ? sets : "\(dateText) · \(sets)"
    }

    static func estimatedOneRepMax(weight: Double, reps: Int) -> Double {
        reps <= 1 ? weight : weight * (1 + Double(reps) / 30)
    }
}
