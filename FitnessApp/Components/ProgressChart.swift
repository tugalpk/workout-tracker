import SwiftUI
import SwiftData
import Charts

/// Bir ya da daha fazla kaynağın grafiği ve seçenekleri: hacim/ağırlık, set seçimi,
/// çoklu seride yükseklik ayarı. Seçimler hatırlanır.
struct ProgressChart: View {
    /// Kaynak ve renk sırası. Renk kaynağa aittir; başka seriler açılıp kapanınca değişmez.
    struct Item: Identifiable {
        let source: ChartSource
        let slot: Int
        var id: String { source.id }
    }

    let items: [Item]
    /// Vücut ağırlığı çizilecekse gün kayıtları.
    var days: [WorkoutDay] = []
    /// "En ağır set" seçeneği (tek hareketin grafiğinde).
    let allowsHeaviest: Bool

    static let maxSeries = 5

    @AppStorage private var metric: TrainingMetric
    @AppStorage("chart.setNumber") private var storedSetNumber = 0
    @AppStorage("chart.stretched") private var stretched = true

    init(items: [Item], days: [WorkoutDay] = [], allowsHeaviest: Bool = false) {
        self.items = items
        self.days = days
        self.allowsHeaviest = allowsHeaviest
        _metric = allowsHeaviest
            ? AppStorage(wrappedValue: .heaviest, "chart.exerciseMetric")
            : AppStorage(wrappedValue: .volume, "chart.metric")
    }

    /// Tek kaynaklı grafik.
    init(source: ChartSource, allowsHeaviest: Bool = false) {
        self.init(items: [Item(source: source, slot: 0)], allowsHeaviest: allowsHeaviest)
    }

    private struct Loaded: Identifiable {
        let item: Item
        let samples: [SetSample]
        var id: String { item.id }
    }

    var body: some View {
        let loaded = items.map { Loaded(item: $0, samples: $0.source.samples) }
        let setCount = loaded.flatMap(\.samples).filter { $0.weight > 0 }.map(\.setNumber).max() ?? 0
        // Hatırlanan seçim bu veride yoksa (ör. 4. set) tüm setler gösterilir.
        let setNumber = (1...max(setCount, 1)).contains(storedSetNumber) ? storedSetNumber : 0
        let series = loaded.map { chartSeries(for: $0, setNumber: setNumber == 0 ? nil : setNumber) }

        VStack(alignment: .leading, spacing: 12) {
            if items.contains(where: { $0.source.isTraining }) {
                metricPicker
                if setCount > 1 {
                    setPicker(count: setCount, selected: setNumber)
                }
            }

            if series.allSatisfy({ $0.points.isEmpty }) {
                Text(L("Bu seçim için henüz kayıt yok.", "No data for this selection yet."))
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 120)
            } else {
                ZoomableChart(series: series, stretched: stretched)
            }

            if items.count > 1 {
                levelControls
            }
        }
        .padding(.vertical, 8)
    }

    private func chartSeries(for loaded: Loaded, setNumber: Int?) -> ChartSeries {
        let source = loaded.item.source
        let points = source.isTraining
            ? ChartMath.dailyValues(loaded.samples, metric: metric, setNumber: setNumber)
            : source.recordedPoints(days: days)
        return ChartSeries(
            id: source.id,
            name: source.isTraining ? "\(source.title) · \(seriesDetail(setNumber: setNumber))" : source.title,
            unit: source.unit,
            color: items.count == 1 ? Theme.accent : Self.color(slot: loaded.item.slot),
            symbol: Self.symbol(slot: loaded.item.slot),
            points: points
        )
    }

    private func seriesDetail(setNumber: Int?) -> String {
        let name: String
        switch metric {
        case .volume: name = L("ort. set hacmi", "avg set volume")
        case .weight: name = L("ort. ağırlık", "avg weight")
        case .heaviest: name = L("en ağır set", "heaviest set")
        }
        guard let setNumber else { return name }
        return L("\(setNumber). set", "set \(setNumber)") + " " + (metric == .volume ? L("hacmi", "volume") : L("ağırlığı", "weight"))
    }

    // MARK: - Renk ve şekil

    static func color(slot: Int) -> Color {
        Theme.chartSeries[slot % Theme.chartSeries.count]
    }

    static func symbol(slot: Int) -> BasicChartSymbolShape {
        let shapes: [BasicChartSymbolShape] = [.circle, .square, .triangle, .diamond, .pentagon]
        return shapes[slot % shapes.count]
    }

    // MARK: - Seçenekler

    private var metricPicker: some View {
        Picker(L("Değer", "Value"), selection: $metric) {
            if allowsHeaviest {
                Text(L("En ağır", "Heaviest")).tag(TrainingMetric.heaviest)
            }
            Text(L("Set hacmi", "Set volume")).tag(TrainingMetric.volume)
            Text(L("Ağırlık", "Weight")).tag(TrainingMetric.weight)
        }
        .pickerStyle(.segmented)
    }

    private func setPicker(count: Int, selected: Int) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(0...count, id: \.self) { number in
                    ChartChip(
                        title: number == 0 ? L("Tüm setler", "All sets") : L("\(number). set", "Set \(number)"),
                        isOn: number == selected
                    ) {
                        storedSetNumber = number
                    }
                }
            }
        }
    }

    private var levelControls: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle(L("İniş çıkışları eşitle", "Match ups and downs"), isOn: $stretched)
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary)
                .tint(Theme.accent)
            Text(stretched
                 ? L("Her çizginin ortalaması kesikli çizgide, oynaması aynı yükseklikte. Küçük değişimler de belli olur.", "Every line's average sits on the dashed line and its swings use the same height, so small changes show too.")
                 : L("Her çizginin ortalaması kesikli çizgide. Yükseklik, ortalamadan yüzde farkı gösterir.", "Every line's average sits on the dashed line. Height shows the percent difference from it."))
                .font(.caption2)
                .foregroundStyle(Theme.textSecondary)
        }
    }
}

/// Grafik seçeneklerinde kullanılan küçük, açılıp kapanan düğme.
struct ChartChip: View {
    let title: String
    let isOn: Bool
    var marker: (symbol: BasicChartSymbolShape, color: Color)?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let marker {
                    marker.symbol
                        .fill(isOn ? marker.color : Theme.textSecondary.opacity(0.4))
                        .frame(width: 9, height: 9)
                }
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(foreground)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 32)
            .background(Capsule().fill(isOn && marker == nil ? Theme.accent : Theme.background))
            .overlay(Capsule().strokeBorder(border, lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var foreground: Color {
        if marker != nil { return isOn ? Theme.textPrimary : Theme.textSecondary }
        return isOn ? Theme.onAccent : Theme.textPrimary
    }

    private var border: Color {
        guard isOn else { return Theme.border }
        return marker?.color ?? Theme.accent
    }
}
