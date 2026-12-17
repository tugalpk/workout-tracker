import SwiftUI
import SwiftData
import PhotosUI
import UIKit

/// Photo Library sekmesi: seçili günün fotoğrafları, tüm fotoğraflar (tarihe göre) ve
/// önce/sonra karşılaştırma.
struct PhotoLibraryView: View {
    @Binding var selectedDate: Date

    var body: some View {
        NavigationStack {
            WeekCalendarScaffold(
                selectedDate: $selectedDate,
                title: L("Fotoğraflar", "Photo Library"),
                isMarked: { $0.hasPhotos }
            ) { weekDays in
                PhotoLibraryContent(
                    selectedDate: $selectedDate,
                    day: DateHelpers.workout(on: selectedDate, in: weekDays)
                )
            }
        }
    }
}

/// Sunulan tam ekran görüntüleyici için hedef.
struct PhotoViewerTarget: Identifiable {
    let id = UUID()
    let photos: [ProgressPhoto]
    let startIndex: Int
}

private struct PhotoLibraryContent: View {
    @Environment(\.modelContext) private var modelContext

    @Binding var selectedDate: Date
    let day: WorkoutDay?

    @Query(sort: \WorkoutDay.date, order: .reverse) private var allDays: [WorkoutDay]

    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var isShowingCamera = false
    @State private var isImporting = false
    @State private var importError: String?
    @State private var viewerTarget: PhotoViewerTarget?
    @State private var isShowingCompare = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 3)

    private var daysWithPhotos: [WorkoutDay] {
        allDays.filter(\.hasPhotos)
    }

    private var totalPhotoCount: Int {
        daysWithPhotos.reduce(0) { $0 + $1.photos.count }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                selectedDaySection

                if !daysWithPhotos.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(L("Tüm Fotoğraflar", "All Photos"))
                            .font(.title3.weight(.bold))
                            .foregroundStyle(Theme.textPrimary)
                        PhotoDateGrid(
                            days: daysWithPhotos,
                            onDateTap: { tappedDay in
                                withAnimation(.snappy) { selectedDate = tappedDay.date }
                            },
                            onPhotoTap: { photo, tappedDay in
                                openViewer(photos: tappedDay.sortedPhotos, photo: photo)
                            }
                        )
                    }
                }
            }
            .padding(16)
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isShowingCompare = true
                } label: {
                    Label(L("Karşılaştır", "Compare"), systemImage: "rectangle.split.2x1")
                }
                .disabled(totalPhotoCount < 2)
            }
        }
        .onChange(of: pickerItems) { _, items in
            guard !items.isEmpty else { return }
            Task { await importPickerItems(items) }
        }
        .fullScreenCover(isPresented: $isShowingCamera) {
            CameraPicker(isPresented: $isShowingCamera) { image in
                importCameraImage(image)
            }
            .ignoresSafeArea()
        }
        .fullScreenCover(item: $viewerTarget) { target in
            PhotoViewer(photos: target.photos, startIndex: target.startIndex)
        }
        .sheet(isPresented: $isShowingCompare) {
            PhotoCompareView(days: daysWithPhotos)
                .presentationBackground(Theme.background)
        }
        .alert(
            L("Fotoğraf eklenemedi", "Couldn't add photo"),
            isPresented: Binding(
                get: { importError != nil },
                set: { if !$0 { importError = nil } }
            )
        ) {
            Button(L("Tamam", "OK"), role: .cancel) {}
        } message: {
            Text(importError ?? "")
        }
    }

    // MARK: - Seçili gün

    private var selectedDaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(DateHelpers.longDayTitle(selectedDate))
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                    if let weight = day?.bodyWeight {
                        Text("\(WeightFormat.string(weight)) kg")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                Spacer()
                if isImporting {
                    ProgressView()
                        .tint(Theme.accent)
                }
            }

            HStack(spacing: 10) {
                PhotosPicker(
                    selection: $pickerItems,
                    maxSelectionCount: 10,
                    matching: .images
                ) {
                    actionLabel(L("Galeriden", "From Library"), systemImage: "photo.on.rectangle")
                }
                .buttonStyle(.plain)

                if CameraPicker.isAvailable {
                    Button {
                        isShowingCamera = true
                    } label: {
                        actionLabel(L("Kamera", "Camera"), systemImage: "camera")
                    }
                    .buttonStyle(.plain)
                }
            }
            .disabled(isImporting)

            if let photos = day?.sortedPhotos, !photos.isEmpty {
                LazyVGrid(columns: columns, spacing: 6) {
                    ForEach(photos) { photo in
                        PhotoThumbnail(photo: photo)
                            .onTapGesture { openViewer(photos: photos, photo: photo) }
                    }
                }
            } else {
                Text(L("Bu güne fotoğraf eklenmemiş.", "No photos for this day."))
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 28)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Theme.border, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                    )
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 1)
        )
    }

    private func actionLabel(_ title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.onAccent)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(Capsule().fill(Theme.accent))
    }

    private func openViewer(photos: [ProgressPhoto], photo: ProgressPhoto) {
        let index = photos.firstIndex { $0.id == photo.id } ?? 0
        viewerTarget = PhotoViewerTarget(photos: photos, startIndex: index)
    }

    // MARK: - İçe aktarma

    private func importPickerItems(_ items: [PhotosPickerItem]) async {
        isImporting = true
        let targetDate = selectedDate
        var failures = 0

        for item in items {
            guard let data = try? await item.loadTransferable(type: Data.self) else {
                failures += 1
                continue
            }
            let prepared = await Task.detached(priority: .userInitiated) {
                ImageProcessing.prepare(data: data)
            }.value
            if let prepared {
                DayOperations.addPhoto(
                    imageData: prepared.full,
                    thumbnailData: prepared.thumbnail,
                    on: targetDate,
                    in: modelContext
                )
            } else {
                failures += 1
            }
        }

        pickerItems = []
        isImporting = false
        if failures > 0 {
            importError = L("\(failures) fotoğraf okunamadı.", "\(failures) photo(s) couldn't be read.")
        }
    }

    private func importCameraImage(_ image: UIImage) {
        let targetDate = selectedDate
        isImporting = true
        Task {
            let prepared = await Task.detached(priority: .userInitiated) {
                ImageProcessing.prepare(image: image)
            }.value
            if let prepared {
                DayOperations.addPhoto(
                    imageData: prepared.full,
                    thumbnailData: prepared.thumbnail,
                    on: targetDate,
                    in: modelContext
                )
            } else {
                importError = L("Fotoğraf işlenemedi.", "Couldn't process the photo.")
            }
            isImporting = false
        }
    }
}
