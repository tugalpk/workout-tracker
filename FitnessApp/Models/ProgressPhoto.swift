import Foundation
import SwiftData

/// Bir güne ait gelişim fotoğrafı. Görselin kopyası uygulamanın içinde saklanır;
/// galeriden silinse bile burada kalır.
@Model
final class ProgressPhoto {
    var id: UUID = UUID()
    var createdAt: Date = Date.now

    /// Tam boy görsel (en uzun kenar ≤ 2048 px, JPEG). Büyük veri olduğu için
    /// SwiftData bunu veritabanı dışında ayrı dosya olarak tutar.
    @Attribute(.externalStorage) var imageData: Data = Data()

    /// Izgara için küçük önizleme (en uzun kenar ≤ 400 px, JPEG).
    var thumbnailData: Data = Data()

    /// Ters ilişki (`WorkoutDay.photos`).
    var day: WorkoutDay?

    init(imageData: Data, thumbnailData: Data) {
        self.id = UUID()
        self.createdAt = .now
        self.imageData = imageData
        self.thumbnailData = thumbnailData
    }
}
