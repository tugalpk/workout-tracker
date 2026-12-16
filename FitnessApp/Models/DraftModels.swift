import Foundation

/// Form ekranlarında kullanılan, henüz veritabanına yazılmamış set taslağı.
/// Değerler `String` tutulur; böylece `.decimalPad` ile yazılan "82,5" gibi
/// girişler kullanıcı "Kaydet"e basana kadar kaybolmaz.
struct DraftSet: Identifiable, Equatable {
    let id = UUID()
    var weightText: String = ""
    var repsText: String = ""

    var parsedWeight: Double? { NumberParsing.weight(from: weightText) }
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

    var trimmedName: String { name.trimmed }
    var validSets: [DraftSet] { sets.filter(\.isValid) }

    /// Kullanıcı henüz hiçbir şey girmediyse true.
    var isPristine: Bool { trimmedName.isEmpty && sets.allSatisfy(\.isEmpty) }

    /// Yeni seti bir önceki setin değerleriyle doldurur (salonda hızlı giriş için).
    mutating func addSet() {
        let last = sets.last
        sets.append(DraftSet(weightText: last?.weightText ?? "", repsText: last?.repsText ?? ""))
    }
}
