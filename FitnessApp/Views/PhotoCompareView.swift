import SwiftUI
import SwiftData
import UIKit

/// Önce / sonra karşılaştırma: iki fotoğraf yan yana, aradaki gün ve kilo farkıyla.
/// Varsayılan olarak en eski ve en yeni fotoğraf seçilir; her taraf dokunarak değiştirilebilir.
struct PhotoCompareView: View {
    @Environment(\.dismiss) private var dismiss

    /// Fotoğrafı olan günler (en yeni üstte).
    let days: [WorkoutDay]

    @State private var before: ProgressPhoto?
    @State private var after: ProgressPhoto?
    @State private var choosingSide: Side?

    enum Side: String, Identifiable {
        case before, after
        var id: String { rawValue }
        var title: String { self == .before ? L("Önce", "Before") : L("Sonra", "After") }
    }

    init(days: [WorkoutDay]) {
        self.days = days
        let oldestFirst = days.reversed().flatMap(\.sortedPhotos)
        _before = State(initialValue: oldestFirst.first)
        _after = State(initialValue: oldestFirst.count > 1 ? oldestFirst.last : nil)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    HStack(alignment: .top, spacing: 10) {
                        slot(.before, photo: before)
                        slot(.after, photo: after)
                    }
                    differenceCard
                }
                .padding(16)
            }
            .background(Theme.background)
            .navigationTitle(L("Karşılaştır", "Compare"))
            .navigationBarTitleDisplayMode(.inline)
            .darkNavigationBar()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Kapat", "Close")) { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        let previousBefore = before
                        before = after
                        after = previousBefore
                    } label: {
                        Image(systemName: "arrow.left.arrow.right")
                    }
                    .accessibilityLabel(L("Yer değiştir", "Swap"))
                    .disabled(before == nil || after == nil)
                }
            }
            .sheet(item: $choosingSide) { side in
                PhotoChooser(
                    title: side.title,
                    days: days,
                    selectedID: side == .before ? before?.id : after?.id
                ) { photo in
                    if side == .before { before = photo } else { after = photo }
                }
                .presentationBackground(Theme.background)
            }
        }
    }

    // MARK: - Parçalar

    private func slot(_ side: Side, photo: ProgressPhoto?) -> some View {
        Button {
            choosingSide = side
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Text(side.title.uppercased())
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.accent)

                ZStack {
                    Rectangle()
                        .fill(Theme.card)
                        .aspectRatio(3.0 / 4.0, contentMode: .fit)
                    if let photo {
                        CompareImage(photo: photo)
                    } else {
                        VStack(spacing: 6) {
                            Image(systemName: "plus.circle")
                                .font(.title2)
                            Text(L("Fotoğraf seç", "Choose photo"))
                                .font(.caption)
                        }
                        .foregroundStyle(Theme.textSecondary)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Theme.border, lineWidth: 1)
                )

                if let day = photo?.day {
                    Text(DateHelpers.shortDate(day.date, withYear: true))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(day.bodyWeight.map { "\(WeightFormat.string($0)) kg" } ?? L("Kilo girilmemiş", "No weight logged"))
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var differenceCard: some View {
        if let beforeDay = before?.day, let afterDay = after?.day {
            let dayCount = DateHelpers.calendar
                .dateComponents([.day], from: beforeDay.date, to: afterDay.date).day ?? 0

            VStack(alignment: .leading, spacing: 8) {
                Label(L("\(abs(dayCount)) gün arayla", "\(abs(dayCount)) days apart"), systemImage: "calendar")
                if let w1 = beforeDay.bodyWeight, let w2 = afterDay.bodyWeight {
                    let delta = ((w2 - w1) * 10).rounded() / 10
                    Label(
                        delta == 0
                            ? L("Kilo değişmedi", "No weight change")
                            : L("Kilo farkı: ", "Weight change: ") + (delta > 0 ? "+" : "−") + "\(WeightFormat.string(abs(delta))) kg",
                        systemImage: "scalemass"
                    )
                } else {
                    Label(L("Kilo farkı için iki günde de Journal'a kilo gir.", "Log your weight in Journal on both days to see the difference."), systemImage: "scalemass")
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .font(.subheadline)
            .foregroundStyle(Theme.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.card))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Theme.border, lineWidth: 1)
            )
        }
    }
}

/// Karşılaştırmadaki büyük görsel (tam boy veriden).
private struct CompareImage: View {
    let photo: ProgressPhoto
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else if let thumb = UIImage(data: photo.thumbnailData) {
                Image(uiImage: thumb)
                    .resizable()
                    .scaledToFill()
            }
        }
        .task(id: photo.id) {
            let data = photo.imageData
            image = await Task.detached(priority: .userInitiated) {
                UIImage(data: data)
            }.value
        }
    }
}

/// Karşılaştırma için fotoğraf seçme ekranı.
private struct PhotoChooser: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let days: [WorkoutDay]
    let selectedID: UUID?
    let onPick: (ProgressPhoto) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                PhotoDateGrid(
                    days: days,
                    selectedPhotoID: selectedID,
                    onPhotoTap: { photo, _ in
                        onPick(photo)
                        dismiss()
                    }
                )
                .padding(16)
            }
            .background(Theme.background)
            .navigationTitle(L("\(title) fotoğrafı", "\(title) photo"))
            .navigationBarTitleDisplayMode(.inline)
            .darkNavigationBar()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Vazgeç", "Cancel")) { dismiss() }
                }
            }
        }
    }
}
