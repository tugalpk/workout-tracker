import Foundation

/// Form ekranlarında kullanılan, henüz veritabanına yazılmamış set taslağı.
/// Değerler `String` tutulur; böylece `.decimalPad` ile yazılan "82,5" gibi
/// girişler kullanıcı "Kaydet"e basana kadar kaybolmaz.
struct DraftSet: Identifiable, Equatable {
    let id = UUID()
    var weightText: String = ""
    var repsText: String = ""

    /// Alanlar boşken soluk gösterilen öneri.
    var suggestion: SetSuggestion? = nil

    /// Ağırlık boş bırakıldıysa ekranda görünen önerilen ağırlık geçerlidir (öneri yoksa 0 kg).
    var parsedWeight: Double? {
        if weightText.trimmed.isEmpty, let suggestion { return suggestion.weight }
        return NumberParsing.weight(from: weightText)
    }

    /// Tekrar öneriden alınmaz: girilmemiş set kaydedilmez.
    var parsedReps: Int? { NumberParsing.reps(from: repsText) }
    var isValid: Bool { parsedWeight != nil && parsedReps != nil }
    var isEmpty: Bool { weightText.trimmed.isEmpty && repsText.trimmed.isEmpty }
}

/// Form ekranlarında kullanılan hareket taslağı.
struct DraftExercise: Identifiable, Equatable {
    let id = UUID()
    var name: String = ""
    var sets: [DraftSet] = [DraftSet()]

    /// Bu hareketin önceki seansının özeti, örn. "14 Ara · 80×8, 80×8".
    var previousSummary: String? = nil

    /// Hareketin geçmişindeki en ağır set; yeni setlere öneri olur.
    var suggestion: SetSuggestion? = nil

    var trimmedName: String { name.trimmed }
    var validSets: [DraftSet] { sets.filter(\.isValid) }

    /// Kullanıcı henüz hiçbir şey girmediyse true.
    var isPristine: Bool { trimmedName.isEmpty && sets.allSatisfy(\.isEmpty) }

    /// Boş bir set ekler. Öneri, geçmişteki ve bu formda girilmiş setlerin en ağırıdır.
    mutating func addSet() {
        let entered = sets.compactMap { draftSet -> SetSuggestion? in
            guard let weight = draftSet.parsedWeight, let reps = draftSet.parsedReps else { return nil }
            return SetSuggestion(weight: weight, reps: reps)
        }
        let candidates = entered + [suggestion].compactMap { $0 }
        sets.append(DraftSet(suggestion: SetSuggestion.best(of: candidates)))
    }
}
