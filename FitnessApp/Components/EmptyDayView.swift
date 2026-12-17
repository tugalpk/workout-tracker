import SwiftUI

/// Seçili günde antrenman yoksa gösterilen boş durum ekranı.
struct EmptyDayView: View {
    let date: Date
    let onAdd: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label(L("Antrenman Yok", "No Workout"), systemImage: "figure.strengthtraining.traditional")
        } description: {
            Text(L("\(DateHelpers.longDayTitle(date)) için kayıtlı bir antrenman bulunmuyor.", "No workout logged for \(DateHelpers.longDayTitle(date))."))
        } actions: {
            Button(action: onAdd) {
                Text(L("+ Antrenman Ekle", "+ Add Workout"))
                    .font(.headline)
                    .foregroundStyle(Theme.onAccent)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 14)
                    .background(Capsule().fill(Theme.accent))
            }
            .buttonStyle(.plain)
            .padding(.top, 8)
        }
    }
}
