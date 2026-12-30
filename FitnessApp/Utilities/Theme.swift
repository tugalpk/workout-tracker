import SwiftUI
import UIKit
import Observation

// MARK: - Görünüm (açık / koyu)

enum AppAppearance: String, CaseIterable, Identifiable {
    case system
    case dark
    case light

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return L("Sistem", "System")
        case .dark: return L("Koyu", "Dark")
        case .light: return L("Açık", "Light")
        }
    }

    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .dark: return .dark
        case .light: return .light
        }
    }
}

// MARK: - Vurgu rengi

/// Seçilebilir vurgu rengi. Açık temada okunabilirlik için ayrı (daha koyu) bir ton kullanılır.
struct AccentPreset: Identifiable, Equatable {
    let id: String
    let turkishName: String
    let englishName: String
    let dark: UInt32
    let light: UInt32

    var name: String { L(turkishName, englishName) }

    static let all: [AccentPreset] = [
        AccentPreset(id: "lavender", turkishName: "Lavanta", englishName: "Lavender", dark: 0x6049B0, light: 0x6049B0),
        AccentPreset(id: "neon", turkishName: "Neon yeşil", englishName: "Neon green", dark: 0xC8F560, light: 0x5B8A0C),
        AccentPreset(id: "indigo", turkishName: "İndigo", englishName: "Indigo", dark: 0x5B7CFA, light: 0x3D5BD9),
        AccentPreset(id: "sage", turkishName: "Adaçayı", englishName: "Sage", dark: 0x8FB59A, light: 0x4E7A5B),
        AccentPreset(id: "apricot", turkishName: "Kayısı", englishName: "Apricot", dark: 0xEDA56A, light: 0xC06A26),
        AccentPreset(id: "coral", turkishName: "Mercan", englishName: "Coral", dark: 0xE8806F, light: 0xC4503D),
        AccentPreset(id: "teal", turkishName: "Turkuaz", englishName: "Teal", dark: 0x5FB3A8, light: 0x2B7D73),
        AccentPreset(id: "bone", turkishName: "Kemik", englishName: "Bone", dark: 0xE6E1D6, light: 0x2E2E34)
    ]

    static let defaultID = "lavender"

    var color: Color { Color.dynamic(light: light, dark: dark) }

    /// Bu renk üzerindeki yazı/ikon rengi (koyu zemine beyaz, açık zemine koyu).
    var onColor: Color {
        Color.dynamic(
            light: Self.isLight(light) ? 0x111116 : 0xFFFFFF,
            dark: Self.isLight(dark) ? 0x111116 : 0xFFFFFF
        )
    }

    /// WCAG bağıl parlaklığına göre açık renk mi?
    static func isLight(_ hex: UInt32) -> Bool {
        func channel(_ value: UInt32) -> Double {
            let c = Double(value) / 255
            return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        let r = channel((hex >> 16) & 0xFF)
        let g = channel((hex >> 8) & 0xFF)
        let b = channel(hex & 0xFF)
        return 0.2126 * r + 0.7152 * g + 0.0722 * b > 0.4
    }
}

// MARK: - Kullanıcı tema ayarları

/// Tema tercihleri. `@Observable` olduğu için `Theme.accent` okuyan her görünüm
/// renk değişince kendiliğinden yeniden çizilir. Tercihler UserDefaults'ta saklanır.
@Observable
final class ThemeSettings {
    static let shared = ThemeSettings()

    private(set) var accentID: String
    private(set) var appearance: AppAppearance
    private(set) var language: AppLanguage

    private static let accentKey = "theme.accent"
    private static let appearanceKey = "theme.appearance"
    private static let languageKey = "app.language"

    private init() {
        let defaults = UserDefaults.standard
        accentID = defaults.string(forKey: Self.accentKey) ?? AccentPreset.defaultID
        appearance = AppAppearance(rawValue: defaults.string(forKey: Self.appearanceKey) ?? "") ?? .dark
        language = AppLanguage(rawValue: defaults.string(forKey: Self.languageKey) ?? "") ?? .tr
    }

    func setLanguage(_ newValue: AppLanguage) {
        language = newValue
        UserDefaults.standard.set(newValue.rawValue, forKey: Self.languageKey)
    }

    var accentPreset: AccentPreset {
        AccentPreset.all.first { $0.id == accentID } ?? AccentPreset.all[0]
    }

    func setAccent(_ preset: AccentPreset) {
        accentID = preset.id
        UserDefaults.standard.set(preset.id, forKey: Self.accentKey)
    }

    func setAppearance(_ newValue: AppAppearance) {
        appearance = newValue
        UserDefaults.standard.set(newValue.rawValue, forKey: Self.appearanceKey)
        applyAppearance()
    }

    /// Açık/koyu tercihini pencerelere uygular. "Sistem" seçilince iPhone ayarına döner.
    func applyAppearance() {
        let style = appearance.interfaceStyle
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                window.overrideUserInterfaceStyle = style
            }
        }
    }
}

// MARK: - Renk paleti

/// Uygulamanın renkleri. Hepsi açık/koyu temaya göre kendini ayarlar.
enum Theme {
    static let background = Color.dynamic(light: 0xF4F4F7, dark: 0x09090D)
    static let card = Color.dynamic(light: 0xFFFFFF, dark: 0x16161D)
    static let border = Color.dynamic(light: 0xE1E1E8, dark: 0x2A2A35)
    static let textPrimary = Color.dynamic(light: 0x111116, dark: 0xFFFFFF)
    static let textSecondary = Color.dynamic(light: 0x6A6A78, dark: 0x9C9CAB)

    /// Takvimde henüz gelmemiş günler: zemine daha yakın, sönük.
    static let futureDayFill = Color.dynamic(light: 0xECECF0, dark: 0x0C0C11)
    static let futureDayBorder = Color.dynamic(light: 0xDCDCE3, dark: 0x1B1B23)
    static let futureDayText = Color.dynamic(light: 0xA3A3AE, dark: 0x5A5A66)

    /// Henüz girilmemiş alanlardaki soluk öneri yazısı.
    static let placeholder = Color.dynamic(light: 0xA3A3AE, dark: 0x5A5A66)

    /// Rekor kupası.
    static let trophy = Color.dynamic(light: 0xB7860B, dark: 0xF2C14E)

    /// Üst üste çizilen grafiklerin renkleri. Sıra renk körlüğünde ayırt edilecek şekilde seçildi; değiştirme.
    static let chartSeries: [Color] = [
        Color.dynamic(light: 0x257DE0, dark: 0x338CED),
        Color.dynamic(light: 0xF47230, dark: 0xE76624),
        Color.dynamic(light: 0x00B894, dark: 0x00A888),
        Color.dynamic(light: 0xF2A600, dark: 0xD28E05),
        Color.dynamic(light: 0xEE7FAC, dark: 0xE24D8B)
    ]

    /// Kullanıcının seçtiği vurgu rengi.
    static var accent: Color { ThemeSettings.shared.accentPreset.color }

    /// Vurgu rengi üzerindeki yazı rengi.
    static var onAccent: Color { ThemeSettings.shared.accentPreset.onColor }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    /// Açık ve koyu temada farklı görünen renk.
    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension View {
    func darkNavigationBar() -> some View {
        self
            .toolbarBackground(Theme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
    }

    func darkTabBar() -> some View {
        self
            .toolbarBackground(Theme.background, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
    }
}
