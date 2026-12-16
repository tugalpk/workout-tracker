import SwiftUI
import UIKit
import SwiftData

/// Izgaradaki tek bir küçük fotoğraf (3:4 oran).
struct PhotoThumbnail: View {
    let photo: ProgressPhoto
    var isSelected: Bool = false

    var body: some View {
        Rectangle()
            .fill(Theme.card)
            .aspectRatio(3.0 / 4.0, contentMode: .fit)
            .overlay {
                if let image = UIImage(data: photo.thumbnailData) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: "photo")
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(isSelected ? Theme.accent : Theme.border, lineWidth: isSelected ? 3 : 1)
            )
            .contentShape(Rectangle())
    }
}

/// Fotoğrafları günlere göre gruplu gösteren ızgara (en yeni gün üstte).
struct PhotoDateGrid: View {
    let days: [WorkoutDay]
    var selectedPhotoID: UUID? = nil
    var onDateTap: ((WorkoutDay) -> Void)? = nil
    let onPhotoTap: (ProgressPhoto, WorkoutDay) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 3)

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 20) {
            ForEach(days, id: \.id) { day in
                VStack(alignment: .leading, spacing: 8) {
                    header(for: day)
                    LazyVGrid(columns: columns, spacing: 6) {
                        ForEach(day.sortedPhotos, id: \.id) { photo in
                            PhotoThumbnail(photo: photo, isSelected: photo.id == selectedPhotoID)
                                .onTapGesture { onPhotoTap(photo, day) }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func header(for day: WorkoutDay) -> some View {
        let label = HStack(spacing: 6) {
            Text(DateHelpers.longDayTitle(day.date))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            if let weight = day.bodyWeight {
                Text("· \(WeightFormat.string(weight)) kg")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 0)
            if onDateTap != nil {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
            }
        }

        if let onDateTap {
            Button { onDateTap(day) } label: { label }
                .buttonStyle(.plain)
        } else {
            label
        }
    }
}
