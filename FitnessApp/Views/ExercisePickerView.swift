import SwiftUI
import SwiftData

/// Hareket kütüphanesinden arayıp seçme ekranı.
/// - Daha önce kaydedilmiş hareketler son kullanılana göre listelenir.
/// - Arama metni kütüphanede yoksa "yeni hareket olarak ekle" seçeneği çıkar.
/// - Seçim, ad (`String`) olarak geri döner; kütüphane kaydı antrenman kaydedilince oluşur.
struct ExercisePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ExerciseDefinition.name) private var definitions: [ExerciseDefinition]

    let currentName: String
    let onPick: (String) -> Void

    @State private var searchText = ""
    @State private var isSearchPresented = false
    @State private var historyTarget: ExerciseDefinition?

    private var query: String { searchText.trimmed }

    /// Yalnızca en az bir kez kaydedilmiş hareketler (yarım kalan/boşalan kayıtlar gizlenir).
    private var library: [ExerciseDefinition] {
        definitions
            .filter { !$0.sessions.isEmpty }
            .sorted { ($0.lastPerformedDate ?? .distantPast) > ($1.lastPerformedDate ?? .distantPast) }
    }

    private var results: [ExerciseDefinition] {
        guard !query.isEmpty else { return library }
        return library.filter { $0.name.localizedStandardContains(query) }
    }

    private var exactMatch: ExerciseDefinition? {
        let key = ExerciseDefinition.normalize(query)
        return library.first { $0.normalizedName == key }
    }

    var body: some View {
        List {
            if !query.isEmpty && exactMatch == nil {
                Section {
                    Button {
                        pick(query)
                    } label: {
                        Label("“\(query)” yeni hareket olarak ekle", systemImage: "plus.circle.fill")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                    }
                }
                .listRowBackground(Theme.card)
            }

            if library.isEmpty && query.isEmpty {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Henüz kayıtlı hareket yok")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Text("Yukarıdaki kutuya hareketin adını yaz. Bir kez kaydettiğin hareketler burada listelenir ve sonraki antrenmanlarda aratıp seçebilirsin.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .padding(.vertical, 6)
                }
                .listRowBackground(Theme.card)
            }

            if !results.isEmpty {
                Section {
                    ForEach(results) { definition in
                        Button {
                            pick(definition.name)
                        } label: {
                            LibraryRow(
                                definition: definition,
                                isCurrent: ExerciseDefinition.normalize(currentName) == definition.normalizedName
                            )
                        }
                        .swipeActions(edge: .trailing) {
                            Button {
                                historyTarget = definition
                            } label: {
                                Label("Geçmiş", systemImage: "clock.arrow.circlepath")
                            }
                            .tint(Color(hex: 0x4A4A5A))
                        }
                        .contextMenu {
                            Button {
                                historyTarget = definition
                            } label: {
                                Label("Geçmişi Gör", systemImage: "clock.arrow.circlepath")
                            }
                        }
                    }
                } header: {
                    Text(query.isEmpty ? "Son kullanılanlar" : "Sonuçlar")
                        .textCase(nil)
                } footer: {
                    Text("Geçmişi görmek için bir hareketi sola kaydır.")
                }
                .listRowBackground(Theme.card)
            } else if !query.isEmpty && !library.isEmpty {
                Section {
                    Text("“\(query)” ile eşleşen kayıtlı hareket yok.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }
                .listRowBackground(Theme.card)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .searchable(
            text: $searchText,
            isPresented: $isSearchPresented,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Hareket ara veya yeni ad yaz"
        )
        .autocorrectionDisabled()
        .textInputAutocapitalization(.words)
        .onSubmit(of: .search) {
            guard !query.isEmpty else { return }
            pick(exactMatch?.name ?? query)
        }
        .navigationTitle("Hareket Seç")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $historyTarget) { definition in
            ExerciseHistoryView(definition: definition)
        }
        .onAppear {
            if library.isEmpty { isSearchPresented = true }
        }
    }

    private func pick(_ name: String) {
        onPick(name)
        dismiss()
    }
}

/// Kütüphane satırı: ad + son seans özeti.
private struct LibraryRow: View {
    let definition: ExerciseDefinition
    let isCurrent: Bool

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(definition.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                if let last = definition.sessions.first {
                    Text("Son: \(LibraryOperations.summary(of: last))")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            if isCurrent {
                Image(systemName: "checkmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
    }
}
