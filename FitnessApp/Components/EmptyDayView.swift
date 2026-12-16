import SwiftUI

/// Seçili günde antrenman yoksa gösterilen boş durum ekranı.
struct EmptyDayView: View {
    let date: Date
    let onAdd: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Antrenman Yok", systemImage: "figure.strengthtraining.traditional")
        } description: {
            Text("\(DateHelpers.longDayTitle(date)) için kayıtlı bir antrenman bulunmuyor.")
        } actions: {
            Button(action: onAdd) {
                Text("+ Antrenman Ekle")
                    .font(.headline)
                    .foregroundStyle(Theme.background)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 14)
                    .background(Capsule().fill(Theme.accent))
            }
            .buttonStyle(.plain)
            .padding(.top, 8)
        }
    }
}
