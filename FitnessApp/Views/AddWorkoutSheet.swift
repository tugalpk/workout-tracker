import SwiftUI
import SwiftData

/// Seçili güne yeni antrenman başlatma ekranı:
/// başlık (hazır şablonlarla) + bir veya daha fazla hareket + setleri.
struct AddWorkoutSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let date: Date

    @State private var title = ""
    @State private var exercises: [DraftExercise] = [DraftExercise()]
    @FocusState private var focusedField: FormField?

    private let templates = ["Push Day", "Pull Day", "Leg Day", "Upper Body", "Lower Body", "Full Body"]

    private var canSave: Bool { !title.trimmed.isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                titleSection

                ForEach($exercises) { $exercise in
                    DraftExerciseSection(
                        exercise: $exercise,
                        headerTitle: "Hareket \(index(of: exercise.id) + 1)",
                        focus: $focusedField,
                        canRemove: exercises.count > 1,
                        onRemove: { removeExercise(id: exercise.id) }
                    )
                }

                Section {
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            exercises.append(DraftExercise())
                        }
                    } label: {
                        Label("Hareket Ekle", systemImage: "plus")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                    }
                } footer: {
                    Text("Ağırlığı boş bırakırsan 0 kg (vücut ağırlığı) olarak kaydedilir. Adı boş hareketler ve tekrarı girilmemiş setler kaydedilmez.")
                }
                .listRowBackground(Theme.card)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Yeni Antrenman")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { save() }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Bitti") { focusedField = nil }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private var titleSection: some View {
        Section {
            TextField("Antrenman adı (örn. Push Day)", text: $title)
                .font(.headline)
                .textInputAutocapitalization(.words)
                .focused($focusedField, equals: .title)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(templates, id: \.self) { template in
                        Button {
                            title = template
                        } label: {
                            Text(template)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(title == template ? Theme.background : Theme.textSecondary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(title == template ? Theme.accent : Theme.background))
                                .overlay(Capsule().strokeBorder(Theme.border, lineWidth: 1))
                        }
                        .buttonStyle(.borderless)
                    }
                }
                .padding(.vertical, 2)
            }
        } header: {
            Text(DateHelpers.longDayTitle(date))
                .textCase(nil)
        }
        .listRowBackground(Theme.card)
    }

    private func index(of id: UUID) -> Int {
        exercises.firstIndex { $0.id == id } ?? 0
    }

    private func removeExercise(id: UUID) {
        withAnimation(.snappy(duration: 0.2)) {
            exercises.removeAll { $0.id == id }
        }
    }

    private func save() {
        WorkoutOperations.createWorkout(
            title: title,
            on: date,
            exercises: exercises,
            in: modelContext
        )
        dismiss()
    }
}

#Preview {
    AddWorkoutSheet(date: .now)
        .modelContainer(PreviewData.container)
        .preferredColorScheme(.dark)
}
