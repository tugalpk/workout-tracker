import Foundation

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

/// Klavyeden gelen sayısal metinleri güvenli şekilde çözer.
enum NumberParsing {
    /// Boş metin 0 kg (vücut ağırlığı) sayılır. Hem "," hem "." ondalık ayırıcı kabul edilir.
    static func weight(from text: String) -> Double? {
        let normalized = text.trimmed.replacingOccurrences(of: ",", with: ".")
        if normalized.isEmpty { return 0 }
        guard let value = Double(normalized), value >= 0, value < 1_000 else { return nil }
        return value
    }

    /// Tekrar sayısı 1…999 aralığında olmalı.
    static func reps(from text: String) -> Int? {
        guard let value = Int(text.trimmed), value > 0, value < 1_000 else { return nil }
        return value
    }
}

enum WeightFormat {
    /// 80 → "80", 82.5 → "82,5" (cihaz diline göre), binlik ayırıcı yok.
    static func string(_ weight: Double) -> String {
        weight.formatted(
            .number
                .precision(.fractionLength(0...2))
                .grouping(.never)
                .locale(ThemeSettings.shared.language.locale)
        )
    }
}
