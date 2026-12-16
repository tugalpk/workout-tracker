import SwiftUI
import SwiftData

/// Bir hareketi kart görünümünde gösteren `List` bölümü:
/// başlık satırı + set satırları + "Set Ekle" butonu.
/// Hem hareket hem setler sola kaydırılarak silinebilir.
struct ExerciseCardSection: View {
    let exercise: ExerciseEntry
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onAddSet: () -> Void
    let onEditSet: (SetEntry) -> Void
    let onDeleteSet: (SetEntry) -> Void
    let onShowHistory: () -> Void

    /// Bu günden önceki son seans (aynı hareket).
    private var previousSession: ExerciseEntry? {
        exercise.definition?.latestSession(before: exercise.workoutDay?.date)
    }

    var body: some View {
        Section {
            titleRow
                .contentShape(Rectangle())
                .onTapGesture(perform: onShowHistory)
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive, action: onDelete) {
                        Label("Hareketi Sil", systemImage: "trash")
                    }
                    Button(action: onEdit) {
                        Label("Düzenle", systemImage: "pencil")
                    }
                    .tint(Color(hex: 0x4A4A5A))
                }

            ForEach(exercise.sortedSets) { setEntry in
                SetRowView(setEntry: setEntry)
                    .contentShape(Rectangle())
                    .onTapGesture { onEditSet(setEntry) }
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            onDeleteSet(setEntry)
                        } label: {
                            Label("Sil", systemImage: "trash")
                        }
                        Button {
                            onEditSet(setEntry)
                        } label: {
                            Label("Düzenle", systemImage: "pencil")
                        }
                        .tint(Color(hex: 0x4A4A5A))
                    }
            }

            Button(action: onAddSet) {
                Label("Set Ekle", systemImage: "plus.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
        }
        .listRowBackground(Theme.card)
        .listRowSeparatorTint(Theme.border)
    }

    private var titleRow: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                if let previousSession {
                    Label("Önceki: \(LibraryOperations.summary(of: previousSession))", systemImage: "clock.arrow.circlepath")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)

            Menu {
                Button(action: onEdit) {
                    Label("Hareketi Değiştir", systemImage: "arrow.triangle.2.circlepath")
                }
                Button(action: onAddSet) {
                    Label("Set Ekle", systemImage: "plus")
                }
                Button(action: onShowHistory) {
                    Label("Geçmişi Gör", systemImage: "clock.arrow.circlepath")
                }
                Divider()
                Button(role: .destructive, action: onDelete) {
                    Label("Hareketi Sil", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 2)
    }

    private var subtitle: String {
        let count = exercise.sets.count
        guard count > 0 else { return "Henüz set yok" }
        let done = exercise.sets.filter(\.isCompleted).count
        return "\(count) set · \(done) tamamlandı"
    }
}

/// "Set 1: 80 kg x 8 tekrar" satırı + tamamlandı işareti.
struct SetRowView: View {
    let setEntry: SetEntry

    var body: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(.snappy(duration: 0.2)) {
                    setEntry.isCompleted.toggle()
                }
            } label: {
                Image(systemName: setEntry.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(setEntry.isCompleted ? Theme.accent : Theme.textSecondary)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(setEntry.isCompleted ? "Tamamlandı" : "Tamamlanmadı")

            Text("Set \(setEntry.setNumber):")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.textSecondary)

            Text("\(WeightFormat.string(setEntry.weight)) kg x \(setEntry.reps) tekrar")
                .font(.body.weight(.semibold).monospacedDigit())
                .foregroundStyle(setEntry.isCompleted ? Theme.textSecondary : Theme.textPrimary)

            Spacer(minLength: 0)
        }
        .padding(.vertical, 2)
    }
}
