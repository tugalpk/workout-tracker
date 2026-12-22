import SwiftUI
import UIKit
import Observation

/// Ekranın üstünde gösterilecek rekor bildirimini tutar.
/// Kayıt ekranları `announce` çağırır, `MainTabView` üstündeki `recordBanner()` gösterir.
@MainActor
@Observable
final class RecordCenter {
    static let shared = RecordCenter()

    private(set) var current: [ExerciseRecords] = []

    @ObservationIgnored private var task: Task<Void, Never>?

    private init() {}

    func announce(_ records: [ExerciseRecords]) {
        guard !records.isEmpty else { return }
        task?.cancel()
        task = Task {
            // Kayıt ekranı kapanırken bildirim arkasında kalmasın.
            try? await Task.sleep(for: .milliseconds(450))
            guard !Task.isCancelled else { return }
            withAnimation(.spring(duration: 0.45, bounce: 0.3)) { current = records }
            UINotificationFeedbackGenerator().notificationOccurred(.success)

            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.25)) { current = [] }
        }
    }

    func dismiss() {
        task?.cancel()
        withAnimation(.easeIn(duration: 0.25)) { current = [] }
    }
}

extension View {
    /// Rekor bildirimini görünümün en üstüne yerleştirir.
    func recordBanner() -> some View {
        overlay(alignment: .top) { RecordBannerHost() }
    }
}

/// Bildirimi izleyen ayrı görünüm; böylece rekor çıkınca sekmeler yeniden çizilmez.
private struct RecordBannerHost: View {
    var body: some View {
        let groups = RecordCenter.shared.current
        ZStack(alignment: .top) {
            if !groups.isEmpty {
                RecordBannerView(groups: groups)
                    .padding(.horizontal, 12)
                    .padding(.top, 4)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }
}

/// Kupalı "Yeni rekor!" kartı. Dokununca veya yukarı kaydırınca kapanır.
private struct RecordBannerView: View {
    let groups: [ExerciseRecords]

    private let maxVisibleGroups = 3

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "trophy.fill")
                .font(.title2)
                .foregroundStyle(Theme.trophy)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Theme.trophy.opacity(0.16)))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 6) {
                Text(L("Yeni rekor!", "New record!"))
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)

                ForEach(groups.prefix(maxVisibleGroups)) { group in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(group.exerciseName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                        ForEach(group.records) { record in
                            recordLine(record)
                        }
                    }
                }

                if groups.count > maxVisibleGroups {
                    let extra = groups.count - maxVisibleGroups
                    Text(L("ve \(extra) harekette daha", "and \(extra) more"))
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Theme.card)
                .shadow(color: .black.opacity(0.35), radius: 16, y: 6)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Theme.trophy.opacity(0.5), lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onTapGesture { RecordCenter.shared.dismiss() }
        .gesture(
            DragGesture(minimumDistance: 12)
                .onEnded { value in
                    if value.translation.height < 0 { RecordCenter.shared.dismiss() }
                }
        )
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private func recordLine(_ record: PersonalRecord) -> some View {
        HStack(spacing: 6) {
            Text("\(record.title): \(WeightFormat.string(record.value)) kg")
                .foregroundStyle(Theme.textPrimary)
            Text(L(
                "(önceki \(WeightFormat.string(record.previous)))",
                "(was \(WeightFormat.string(record.previous)))"
            ))
            .foregroundStyle(Theme.textSecondary)
        }
        .font(.footnote.monospacedDigit())
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
}
