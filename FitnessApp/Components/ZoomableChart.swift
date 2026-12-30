import SwiftUI
import Charts

/// Grafikte çizilecek tek bir seri (gerçek değerleriyle).
struct ChartSeries: Identifiable {
    let id: String
    let name: String
    let unit: String
    let color: Color
    let symbol: BasicChartSymbolShape
    let points: [ChartPoint]
}

/// Uygulamadaki tüm grafikler bu görünümü kullanır.
///
/// İki parmakla yalnızca yatayda (tarih ekseninde) yakınlaşır ve yana kaydırılır; yükseklik ve
/// dikey ölçek hiç değişmez. Birden fazla seri varsa her biri kendi ortalamasına göre
/// hizalanır, böylece farklı birimler ve ağırlıklar aynı yükseklikte karşılaştırılır.
struct ZoomableChart: View {
    let series: [ChartSeries]
    /// Çoklu seride her çizginin iniş çıkışlarını aynı yüksekliğe büyütür.
    let stretched: Bool
    let highlightedDate: Date?

    private let window: ChartWindow
    private let plotted: [PlottedSeries]
    private let verticalDomain: ClosedRange<Double>

    @State private var visibleLength: TimeInterval
    @State private var scrollStart: Date
    @State private var pinchOrigin: (start: Date, length: TimeInterval)?
    @State private var selectedDate: Date?
    @State private var plot = PlotFrame()

    /// Kaydırılan çizimin tamamının (`window` boyunca) yeri. Kaydırırken sürekli değiştiği için
    /// gözlenmeyen bir nesnede durur; `@State` değer olsaydı her karede grafik yeniden çizilirdi.
    private final class PlotFrame {
        var rect: CGRect = .zero
    }

    private struct PlottedSeries: Identifiable {
        let series: ChartSeries
        let points: [ChartPoint]
        var id: String { series.id }
    }

    init(series: [ChartSeries], stretched: Bool = true, highlightedDate: Date? = nil) {
        self.series = series
        self.stretched = stretched
        self.highlightedDate = highlightedDate

        let isLevelled = series.count > 1
        let plotted = series.map { item in
            PlottedSeries(
                series: item,
                points: isLevelled ? ChartMath.levelled(item.points, stretched: stretched) : item.points
            )
        }
        self.plotted = plotted
        verticalDomain = ChartMath.verticalDomain(plotted.flatMap(\.points).map(\.value))

        let window = ChartWindow(dates: series.flatMap(\.points).map(\.date))
        self.window = window
        let length = window.clampedLength(ChartWindow.defaultLength)
        _visibleLength = State(initialValue: length)
        _scrollStart = State(initialValue: window.end.addingTimeInterval(-length))
    }

    private var isLevelled: Bool { series.count > 1 }
    private var length: TimeInterval { window.clampedLength(visibleLength) }
    private var isZoomedIn: Bool { length < window.totalLength - 1 }

    /// Dokunulan yere en yakın kayıt günü.
    private var snappedDate: Date? {
        guard let selectedDate else { return nil }
        return ChartMath.nearest(to: selectedDate, in: series.flatMap(\.points))?.date
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            chart
            legend
            hint
        }
        .onChange(of: window) { old, new in
            // Yeni kayıt eklenince sona git; yalnızca seri açılıp kapandıysa bakılan yerde kal.
            visibleLength = new.clampedLength(visibleLength)
            scrollStart = old.end == new.end
                ? new.clampedStart(scrollStart, length: visibleLength)
                : new.end.addingTimeInterval(-visibleLength)
        }
    }

    // MARK: - Çizim

    private var chart: some View {
        Chart {
            if isLevelled {
                RuleMark(y: .value("Ortalama", 0))
                    .foregroundStyle(Theme.textSecondary.opacity(0.5))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }
            if let snappedDate {
                RuleMark(x: .value("Seçilen", snappedDate))
                    .foregroundStyle(Theme.textSecondary)
                    .lineStyle(StrokeStyle(lineWidth: 1))
            }
            ForEach(plotted) { item in
                marks(for: item)
            }
        }
        .chartXScale(domain: window.start...window.end)
        .chartYScale(domain: verticalDomain)
        .chartLegend(.hidden)
        .chartXAxis { dateAxis }
        .chartYAxis { valueAxis }
        .chartScrollableAxes(.horizontal)
        .chartXVisibleDomain(length: length)
        .chartScrollPosition(x: $scrollStart)
        .chartBackground { proxy in
            GeometryReader { geometry in
                let frame = proxy.plotFrame.map { geometry[$0] } ?? .zero
                Color.clear
                    .onChange(of: frame, initial: true) { _, newFrame in plot.rect = newFrame }
            }
        }
        .frame(height: 200)
        .contentShape(Rectangle())
        .simultaneousGesture(pinch)
        .simultaneousGesture(tap)
        .accessibilityIdentifier("zoomableChart")
    }

    @ChartContentBuilder
    private func marks(for item: PlottedSeries) -> some ChartContent {
        ForEach(item.points) { point in
            LineMark(
                x: .value("Tarih", point.date),
                y: .value("Değer", point.value),
                series: .value("Seri", item.id)
            )
            .foregroundStyle(item.series.color)
            .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            .interpolationMethod(.monotone)

            PointMark(
                x: .value("Tarih", point.date),
                y: .value("Değer", point.value)
            )
            .foregroundStyle(item.series.color)
            .symbol(item.series.symbol)
            .symbolSize(isHighlighted(point.date) ? 90 : 36)
        }
    }

    private func isHighlighted(_ date: Date) -> Bool {
        if let snappedDate { return snappedDate == date }
        return highlightedDate.map { DateHelpers.isSameDay($0, date) } ?? false
    }

    private var dateAxis: some AxisContent {
        let stride = dateStride
        return AxisMarks(values: .stride(by: stride.component, count: stride.count)) { _ in
            AxisGridLine().foregroundStyle(Theme.border)
            AxisValueLabel(format: stride.format.locale(DateHelpers.locale))
        }
    }

    /// Görünen süreye göre tarih etiketlerinin aralığı.
    private var dateStride: (component: Calendar.Component, count: Int, format: Date.FormatStyle) {
        let dayMonth = Date.FormatStyle.dateTime.day().month(.abbreviated)
        let monthYear = Date.FormatStyle.dateTime.month(.abbreviated).year(.twoDigits)
        switch length / ChartWindow.day {
        case ..<10: return (.day, 2, dayMonth)
        case ..<24: return (.day, 5, dayMonth)
        case ..<50: return (.day, 10, dayMonth)
        case ..<100: return (.day, 20, dayMonth)
        case ..<200: return (.month, 1, monthYear)
        case ..<400: return (.month, 3, monthYear)
        case ..<800: return (.month, 6, monthYear)
        default: return (.year, 1, Date.FormatStyle.dateTime.year())
        }
    }

    @AxisContentBuilder
    private var valueAxis: some AxisContent {
        if !isLevelled {
            AxisMarks { _ in
                AxisGridLine().foregroundStyle(Theme.border)
                AxisValueLabel()
            }
        } else if !stretched {
            AxisMarks { value in
                AxisGridLine().foregroundStyle(Theme.border)
                AxisValueLabel {
                    if let percent = value.as(Double.self) {
                        Text(verbatim: "\(percent > 0 ? "+" : "")\(WeightFormat.string(percent))%")
                    }
                }
            }
        }
    }

    // MARK: - Hareketler

    /// Dokunulan güne en yakın kaydı seçer; seçili kayda yeniden dokunmak seçimi kaldırır.
    private var tap: some Gesture {
        SpatialTapGesture()
            .onEnded { value in
                guard plot.rect.width > 0 else { return }
                let fraction = (value.location.x - plot.rect.minX) / plot.rect.width
                let date = window.start.addingTimeInterval(window.totalLength * fraction)
                let nearest = ChartMath.nearest(to: date, in: series.flatMap(\.points))?.date
                selectedDate = nearest == snappedDate ? nil : nearest
            }
    }

    private var pinch: some Gesture {
        MagnifyGesture(minimumScaleDelta: 0.01)
            .onChanged { value in
                let origin = pinchOrigin ?? (start: scrollStart, length: length)
                pinchOrigin = origin
                let zoomed = window.zoomed(
                    from: origin.start,
                    length: origin.length,
                    magnification: value.magnification,
                    anchor: min(max(value.startAnchor.x, 0), 1)
                )
                visibleLength = zoomed.length
                scrollStart = zoomed.start
            }
            .onEnded { _ in pinchOrigin = nil }
    }

    // MARK: - Değerler

    private var legend: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(series) { item in
                legendRow(item)
            }
        }
    }

    private func legendRow(_ item: ChartSeries) -> some View {
        let point = snappedDate.flatMap { ChartMath.nearest(to: $0, in: item.points) } ?? item.points.last
        return HStack(alignment: .firstTextBaseline, spacing: 8) {
            item.symbol
                .fill(item.color)
                .frame(width: 9, height: 9)
            Text(item.name)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
            Spacer(minLength: 8)
            if let point {
                Text(verbatim: "\(Self.number(point.value)) \(item.unit)")
                    .fontWeight(.semibold)
                    .monospacedDigit()
                    .foregroundStyle(Theme.textPrimary)
                Text(legendDetail(point: point, item: item))
                    .foregroundStyle(Theme.textSecondary)
            } else {
                Text(L("Kayıt yok", "No data"))
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .font(.caption)
        .accessibilityElement(children: .combine)
    }

    private func legendDetail(point: ChartPoint, item: ChartSeries) -> String {
        let date = DateHelpers.shortDate(point.date)
        guard isLevelled else { return date }
        let mean = Self.number(ChartMath.average(item.points.map(\.value)))
        return L("\(date) · ort. \(mean)", "\(date) · avg \(mean)")
    }

    private static func number(_ value: Double) -> String {
        WeightFormat.string((value * 10).rounded() / 10)
    }

    private var hint: some View {
        HStack(spacing: 8) {
            Text(L("İki parmakla yakınlaştır, yana kaydır, değer için dokun.", "Pinch to zoom, swipe sideways, tap for values."))
                .font(.caption2)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button(L("Tümü", "All")) {
                visibleLength = window.totalLength
                scrollStart = window.start
            }
            .font(.caption.weight(.semibold))
            .buttonStyle(.borderless)
            .disabled(!isZoomedIn)
            .accessibilityLabel(L("Tüm kayıtları göster", "Show all entries"))
        }
    }
}
