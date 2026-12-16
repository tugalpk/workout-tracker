import SwiftUI

/// Koyu tema renk paleti.
enum Theme {
    static let background = Color(hex: 0x09090D)
    static let card = Color(hex: 0x16161D)
    static let border = Color(hex: 0x2A2A35)
    static let textPrimary = Color.white
    static let textSecondary = Color(hex: 0x9C9CAB)
    static let accent = Color(hex: 0xC8F560)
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
