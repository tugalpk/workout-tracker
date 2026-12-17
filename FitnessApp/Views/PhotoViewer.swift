import SwiftUI
import SwiftData
import UIKit

/// Tam ekran fotoğraf görüntüleyici: sağa/sola kaydırarak geçiş, silme.
struct PhotoViewer: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var photos: [ProgressPhoto]
    @State private var selection: UUID
    @State private var isConfirmingDelete = false

    init(photos: [ProgressPhoto], startIndex: Int) {
        _photos = State(initialValue: photos)
        let safeIndex = photos.indices.contains(startIndex) ? startIndex : 0
        _selection = State(initialValue: photos.isEmpty ? UUID() : photos[safeIndex].id)
    }

    private var currentPhoto: ProgressPhoto? {
        photos.first { $0.id == selection }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            TabView(selection: $selection) {
                ForEach(photos) { photo in
                    FullPhoto(photo: photo)
                        .tag(photo.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: photos.count > 1 ? .automatic : .never))
            .ignoresSafeArea()

            VStack {
                topBar
                Spacer()
            }
        }
        .confirmationDialog(L("Fotoğraf silinsin mi?", "Delete photo?"), isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button(L("Fotoğrafı Sil", "Delete Photo"), role: .destructive) { deleteCurrent() }
        } message: {
            Text(L("Bu işlem geri alınamaz. Galerindeki orijinal fotoğraf etkilenmez.", "This can't be undone. The original in your photo library isn't affected."))
        }
    }

    private var topBar: some View {
        HStack {
            circleButton(systemName: "xmark") { dismiss() }
                .accessibilityLabel(L("Kapat", "Close"))

            Spacer()

            if let date = currentPhoto?.day?.date {
                Text(DateHelpers.longDayTitle(date))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(.black.opacity(0.5)))
            }

            Spacer()

            circleButton(systemName: "trash") { isConfirmingDelete = true }
                .accessibilityLabel(L("Sil", "Delete"))
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func circleButton(systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Circle().fill(.black.opacity(0.5)))
        }
        .buttonStyle(.plain)
    }

    private func deleteCurrent() {
        guard let photo = currentPhoto,
              let index = photos.firstIndex(where: { $0.id == photo.id }) else { return }

        photos.remove(at: index)
        DayOperations.delete(photo, in: modelContext)

        if photos.isEmpty {
            dismiss()
        } else {
            selection = photos[min(index, photos.count - 1)].id
        }
    }
}

/// Tam boy görsel; veriyi sayfa görünür olduğunda çözer.
private struct FullPhoto: View {
    let photo: ProgressPhoto
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            } else {
                ProgressView()
                    .tint(.white)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: photo.id) {
            let data = photo.imageData
            image = await Task.detached(priority: .userInitiated) {
                UIImage(data: data)
            }.value
        }
    }
}
