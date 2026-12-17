import Foundation

/// Uygulama dili. Seçim `ThemeSettings` içinde saklanır; değiştiği an tüm ekranlar
/// yeniden çizilir (uygulamayı kapatıp açmaya gerek yok).
enum AppLanguage: String, CaseIterable, Identifiable {
    case tr
    case en

    var id: String { rawValue }

    /// Dil seçicide her dil kendi adıyla görünür.
    var title: String {
        switch self {
        case .tr: return "Türkçe"
        case .en: return "English"
        }
    }

    var locale: Locale {
        switch self {
        case .tr: return Locale(identifier: "tr_TR")
        case .en: return Locale(identifier: "en_US")
        }
    }
}

/// Seçili dile göre metni döndürür: `"Kaydet"`.
/// Görünümlerin `body`'si içinde çağrıldığında dil değişikliği otomatik izlenir.
func L(_ turkish: String, _ english: String) -> String {
    ThemeSettings.shared.language == .en ? english : turkish
}
