import Foundation

/// Grafikte tek bir nokta.
struct ChartPoint: Identifiable, Equatable {
    let date: Date
    let value: Double
    var id: Date { date }
}

/// Antrenman grafiklerinde her gün için hesaplanan değer.
enum TrainingMetric: String {
    /// Ortalama set hacmi (ağırlık × tekrar).
    case volume
    /// Ortalama set ağırlığı.
    case weight
    /// Günün en ağır seti.
    case heaviest
}

/// Grafiğe girecek tek bir set.
struct SetSample {
    let date: Date
    let setNumber: Int
    let weight: Double
    let reps: Int
}

/// Grafik hesapları. Arayüzden ve veritabanından bağımsızdır.
enum ChartMath {

    // MARK: - Günlük değerler

    /// Setleri gün gün tek değere indirger. `setNumber` verilirse yalnızca o sıradaki setler sayılır.
    /// Ağırlıksız setlerin hacmi olmadığı için ortalamaya katılmaz.
    static func dailyValues(_ samples: [SetSample], metric: TrainingMetric, setNumber: Int?) -> [ChartPoint] {
        let used = samples.filter { $0.weight > 0 && (setNumber == nil || $0.setNumber == setNumber) }
        return Dictionary(grouping: used, by: \.date)
            .map { date, sets in
                let value: Double
                switch metric {
                case .volume: value = average(sets.map { $0.weight * Double($0.reps) })
                case .weight: value = average(sets.map(\.weight))
                case .heaviest: value = sets.map(\.weight).max() ?? 0
                }
                return ChartPoint(date: date, value: value)
            }
            .sorted { $0.date < $1.date }
    }

    static func average(_ values: [Double]) -> Double {
        values.isEmpty ? 0 : values.reduce(0, +) / Double(values.count)
    }

    // MARK: - Üst üste çizim

    /// Seriyi kendi ortalamasına göre yeniden ölçekler; ortalama her zaman 0 yüksekliğine gelir.
    /// - `stretched == false`: ortalamadan yüzde fark (10 = ortalamanın %10 üstü).
    /// - `stretched == true`: ortalamadan en uzak nokta 1 (ya da −1) olur; küçük değişimler de görünür.
    static func levelled(_ points: [ChartPoint], stretched: Bool) -> [ChartPoint] {
        let mean = average(points.map(\.value))
        let largestDeviation = points.map { abs($0.value - mean) }.max() ?? 0
        return points.map { point in
            let deviation = point.value - mean
            let scaled: Double
            if stretched {
                // Yuvarlama farkı dalgalanma gibi büyütülmesin.
                scaled = largestDeviation > 0.0001 ? deviation / largestDeviation : 0
            } else {
                scaled = mean == 0 ? 0 : deviation / mean * 100
            }
            return ChartPoint(date: point.date, value: scaled)
        }
    }

    /// Dikey aralık: tüm veriden bir kez hesaplanır, yakınlaştırınca değişmez.
    static func verticalDomain(_ values: [Double]) -> ClosedRange<Double> {
        guard let low = values.min(), let high = values.max() else { return 0...1 }
        let padding = high - low > 0.0001 ? (high - low) * 0.12 : max(abs(high) * 0.05, 1)
        return (low - padding)...(high + padding)
    }

    /// Verilen tarihe en yakın nokta.
    static func nearest(to date: Date, in points: [ChartPoint]) -> ChartPoint? {
        points.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
    }
}

/// Grafiğin yatay kapsamı ve görünen bölümü.
struct ChartWindow: Equatable {
    static let day: TimeInterval = 86_400
    static let minimumLength = 7 * day
    static let defaultLength = 90 * day

    let start: Date
    let end: Date

    var totalLength: TimeInterval { end.timeIntervalSince(start) }

    init(dates: [Date]) {
        let first = dates.min() ?? .now
        let last = dates.max() ?? .now
        let span = last.timeIntervalSince(first)
        // Uç noktalar kenarda kesilmesin; toplam kapsam en az bir hafta olsun.
        let padding = max(span * 0.04, Self.day, (Self.minimumLength - span) / 2)
        start = first.addingTimeInterval(-padding)
        end = last.addingTimeInterval(padding)
    }

    /// Görünen süreyi [bir hafta, tüm kayıtlar] aralığında tutar.
    func clampedLength(_ length: TimeInterval) -> TimeInterval {
        min(max(length, Self.minimumLength), totalLength)
    }

    func clampedStart(_ date: Date, length: TimeInterval) -> Date {
        let latest = end.addingTimeInterval(-length)
        return max(start, min(date, latest))
    }

    /// Pinch sonrası görünen bölüm. Parmakların arasındaki tarih (`anchor`, 0 sol … 1 sağ) yerinde kalır.
    func zoomed(
        from visibleStart: Date,
        length: TimeInterval,
        magnification: Double,
        anchor: Double
    ) -> (start: Date, length: TimeInterval) {
        let newLength = clampedLength(length / max(magnification, 0.01))
        let anchorDate = visibleStart.addingTimeInterval(length * anchor)
        let newStart = anchorDate.addingTimeInterval(-newLength * anchor)
        return (clampedStart(newStart, length: newLength), newLength)
    }
}
