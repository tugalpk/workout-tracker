import Foundation
import SwiftData

/// Bir set için öneri: şimdiye kadarki en yüksek ağırlık ve o ağırlıkta yapılan en çok tekrar.
/// Formlarda soluk yer tutucu olarak gösterilir; kullanıcı girmeden set olarak kaydedilmez.
struct SetSuggestion: Equatable {
    let weight: Double
    let reps: Int

    var weightText: String { WeightFormat.string(weight) }
    var repsText: String { String(reps) }

    /// En ağır set (eşitlikte daha çok tekrar).
    static func best(of candidates: [SetSuggestion]) -> SetSuggestion? {
        candidates.max { lhs, rhs in
            lhs.weight == rhs.weight ? lhs.reps < rhs.reps : lhs.weight < rhs.weight
        }
    }
}

/// Kırılan tek bir rekor.
struct PersonalRecord: Identifiable, Equatable {
    enum Kind {
        case maxWeight
        case setVolume
    }

    let id = UUID()
    let kind: Kind
    let value: Double
    let previous: Double

    var title: String {
        switch kind {
        case .maxWeight: return L("Maksimum ağırlık", "Max weight")
        case .setVolume: return L("Maksimum set hacmi", "Max set volume")
        }
    }
}

/// Bir harekette aynı kayıtla kırılan rekorlar.
struct ExerciseRecords: Identifiable, Equatable {
    let id = UUID()
    let exerciseName: String
    let records: [PersonalRecord]
}

/// Hareket bazında kişisel rekor hesapları.
enum RecordOperations {

    /// Bir hareketin rekor değerleri: en yüksek ağırlık ve tek setteki en yüksek hacim.
    struct Baseline {
        private(set) var maxWeight: Double
        private(set) var maxSetVolume: Double

        init?(weightsAndReps: [(weight: Double, reps: Int)]) {
            guard let first = weightsAndReps.first else { return nil }
            maxWeight = first.weight
            maxSetVolume = first.weight * Double(first.reps)
            for item in weightsAndReps.dropFirst() {
                include(weight: item.weight, reps: item.reps)
            }
        }

        mutating func include(weight: Double, reps: Int) {
            maxWeight = max(maxWeight, weight)
            maxSetVolume = max(maxSetVolume, weight * Double(reps))
        }
    }

    /// Hareketin şu an kayıtlı tüm setlerinden rekor değerleri. Hiç set yoksa nil.
    static func baseline(for definition: ExerciseDefinition?, excluding excluded: SetEntry? = nil) -> Baseline? {
        let sets = (definition?.sessions ?? []).flatMap(\.sets)
            .filter { $0.persistentModelID != excluded?.persistentModelID }
        return Baseline(weightsAndReps: sets.map { (weight: $0.weight, reps: $0.reps) })
    }

    /// Yeni setleri önceki değerlerle karşılaştırır. Eşitlik rekor sayılmaz.
    ///
    /// Hareketin ilk seti karşılaştırılacak bir şey olmadığı için rekor sayılmaz, sonrakilere
    /// taban olur. Aynı anda birden çok set kaydedilirse her rekor türü bir kez döner.
    static func records(
        adding newSets: [(weight: Double, reps: Int)],
        to baseline: Baseline?
    ) -> [PersonalRecord] {
        var remaining = newSets
        let start: Baseline
        if let baseline {
            start = baseline
        } else if let first = newSets.first, let initial = Baseline(weightsAndReps: [first]) {
            start = initial
            remaining.removeFirst()
        } else {
            return []
        }

        var updated = start
        for item in remaining {
            updated.include(weight: item.weight, reps: item.reps)
        }

        // Ondalık çarpımlardaki yuvarlama farkı rekor sayılmasın.
        let tolerance = 0.001
        var result: [PersonalRecord] = []
        if updated.maxWeight > start.maxWeight + tolerance {
            result.append(PersonalRecord(kind: .maxWeight, value: updated.maxWeight, previous: start.maxWeight))
        }
        if updated.maxSetVolume > start.maxSetVolume + tolerance {
            result.append(PersonalRecord(kind: .setVolume, value: updated.maxSetVolume, previous: start.maxSetVolume))
        }
        return result
    }

    static func grouped(_ records: [PersonalRecord], exerciseName: String) -> [ExerciseRecords] {
        records.isEmpty ? [] : [ExerciseRecords(exerciseName: exerciseName, records: records)]
    }
}
