import SwiftUI

/// Henüz geliştirilmemiş sekmeler için "Yakında Eklenecek" ekranı.
struct PlaceholderView: View {
    let title: String
    let systemImage: String
    let message: String

    var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label(title, systemImage: systemImage)
            } description: {
                VStack(spacing: 8) {
                    Text(L("Yakında Eklenecek", "Coming Soon"))
                        .font(.headline)
                        .foregroundStyle(Theme.accent)
                    Text(message)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .darkNavigationBar()
        }
    }
}
