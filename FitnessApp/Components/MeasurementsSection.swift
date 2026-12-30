import SwiftUI
import SwiftData

/// Günlük sekmesinde kilonun altındaki ölçüler: her satırda ad, kalıcı not ve o günün değeri.
struct MeasurementsSection: View {
    @Query(sort: [SortDescriptor(\MeasurementType.sortOrder), SortDescriptor(\MeasurementType.name)])
    private var types: [MeasurementType]

    let date: Date
    var focus: FocusState<FormField?>.Binding

    let onPresent: (MeasurementPresentation) -> Void

    var body: some View {
        Section {
            ForEach(types) { type in
                MeasurementRow(type: type, date: date, focus: focus) {
                    onPresent(.detail(type))
                }
            }
            Button {
                onPresent(.newType)
            } label: {
                Label(L("Yeni ölçü ekle", "Add measurement"), systemImage: "plus")
            }
            Button {
                onPresent(.comparison)
            } label: {
                Label(L("Grafikleri karşılaştır", "Compare charts"), systemImage: "chart.xyaxis.line")
            }
        } header: {
            Text(L("Ölçüler", "Measurements")).textCase(nil)
        } footer: {
            Text(L("Grafiği görmek ve bölge bağlamak için ölçünün adına dokun.", "Tap a measurement's name for its chart and linked muscles."))
        }
        .listRowBackground(Theme.card)
    }
}

/// Ölçüler bölümünden açılan pencereler.
enum MeasurementPresentation {
    case detail(MeasurementType)
    case comparison
    case newType
}

/// Pencereleri listenin tamamına bağlar. `Section`'a bağlanan pencere her satıra ayrı ayrı
/// uygulanır ve açılmaz.
struct MeasurementPresenter: ViewModifier {
    @Environment(\.modelContext) private var modelContext
    @Binding var presented: MeasurementPresentation?
    @State private var newName = ""

    private var openedType: Binding<MeasurementType?> {
        Binding(
            get: { if case .detail(let type) = presented { return type } else { return nil } },
            set: { if $0 == nil { presented = nil } }
        )
    }

    private var isComparing: Binding<Bool> {
        Binding(
            get: { if case .comparison = presented { return true } else { return false } },
            set: { if !$0 { presented = nil } }
        )
    }

    private var isAdding: Binding<Bool> {
        Binding(
            get: { if case .newType = presented { return true } else { return false } },
            set: { if !$0 { presented = nil } }
        )
    }

    func body(content: Content) -> some View {
        content
            .alert(L("Yeni Ölçü", "New Measurement"), isPresented: isAdding) {
                TextField(L("Örn. Ön kol", "e.g. Forearm"), text: $newName)
                Button(L("Vazgeç", "Cancel"), role: .cancel) { newName = "" }
                Button(L("Ekle", "Add")) {
                    MeasurementOperations.findOrCreate(named: newName, in: modelContext)
                    newName = ""
                }
            }
            .sheet(item: openedType) { type in
                MeasurementSheet(type: type)
                    .presentationBackground(Theme.background)
            }
            .sheet(isPresented: isComparing) {
                ChartCompareSheet()
                    .presentationBackground(Theme.background)
            }
    }
}

/// Tek bir ölçünün günlük satırı. Yazdıkça otomatik kaydeder.
private struct MeasurementRow: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var type: MeasurementType
    let date: Date
    var focus: FocusState<FormField?>.Binding
    let onOpen: () -> Void

    @State private var valueText: String
    /// Kayıttaki değerle aynı olan son metin; kullanıcı değiştirmediyse geri yazılmaz.
    @State private var syncedText: String

    init(type: MeasurementType, date: Date, focus: FocusState<FormField?>.Binding, onOpen: @escaping () -> Void) {
        self.type = type
        self.date = date
        self.focus = focus
        self.onOpen = onOpen
        let text = Self.text(for: type.entry(on: date)?.value)
        _valueText = State(initialValue: text)
        _syncedText = State(initialValue: text)
    }

    private static func text(for value: Double?) -> String {
        value.map { WeightFormat.string($0) } ?? ""
    }

    /// Yazılan değer; geçersizse `nil` (boş metin geçerlidir ve kaydı siler).
    private var parsed: (isValid: Bool, value: Double?) {
        guard !valueText.trimmed.isEmpty else { return (true, nil) }
        guard let value = NumberParsing.weight(from: valueText),
              MeasurementOperations.validRange.contains(value) else { return (false, nil) }
        return (true, value)
    }

    var body: some View {
        // Silinen ölçünün satırı listeden kalkarken bir kez daha çizilebilir.
        if type.modelContext != nil {
            content
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Button(action: onOpen) {
                        HStack(spacing: 5) {
                            Text(type.displayName)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(L("Grafiği ve kayıtları açar", "Opens the chart and entries"))

                    MeasurementNoteField(type: type)
                        .focused(focus, equals: .measurementNote(type.id))
                }
                NumericInputField(
                    placeholder: "–",
                    text: $valueText,
                    unit: MeasurementType.unit,
                    keyboard: .decimalPad,
                    field: .measurement(type.id),
                    focus: focus
                )
                .frame(width: 112)
                .accessibilityIdentifier("measurement-\(type.normalizedName)")
            }

            if !parsed.isValid {
                Text(L("Geçerli bir ölçü gir (1–300 cm).", "Enter a valid size (1–300 cm)."))
                    .font(.caption)
                    .foregroundStyle(.red)
            } else if let previous = type.latestEntry(before: date), let previousDate = previous.day?.date {
                Text(previousText(value: previous.value, date: previousDate))
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .padding(.vertical, 2)
        .task(id: valueText) {
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            save()
        }
        .onChange(of: focus.wrappedValue) { save() }
        .onChange(of: type.entry(on: date)?.value) { _, newValue in
            // Ayrıntı ekranında silinen kayıt burada da kalksın.
            guard focus.wrappedValue != .measurement(type.id) else { return }
            valueText = Self.text(for: newValue)
            syncedText = valueText
        }
        .onDisappear { save() }
    }

    private func previousText(value: Double, date: Date) -> String {
        let base = L("Önceki: ", "Previous: ") + "\(WeightFormat.string(value)) cm · \(DateHelpers.shortDate(date))"
        guard let current = parsed.value else { return base }
        let delta = ((current - value) * 10).rounded() / 10
        if delta == 0 { return base + L(" · değişim yok", " · no change") }
        return base + " · \(delta > 0 ? "+" : "−")\(WeightFormat.string(abs(delta))) cm"
    }

    private func save() {
        guard type.modelContext != nil, valueText != syncedText, parsed.isValid else { return }
        MeasurementOperations.setValue(parsed.value, for: type, on: date, in: modelContext)
        syncedText = valueText
    }
}

/// Ölçünün kalıcı notu: küçük ve soluk. Boşken örnek bir not gösterir.
struct MeasurementNoteField: View {
    @Bindable var type: MeasurementType

    var body: some View {
        TextField(
            L("Not", "Note"),
            text: $type.note,
            prompt: Text(L("Not ekle, örn. antrenmandan sonra", "Add a note, e.g. after training"))
                .foregroundStyle(Theme.placeholder),
            axis: .vertical
        )
        .font(.caption)
        .foregroundStyle(Theme.textSecondary)
        .lineLimit(1...3)
        .accessibilityLabel(L("\(type.displayName) notu", "\(type.displayName) note"))
    }
}
