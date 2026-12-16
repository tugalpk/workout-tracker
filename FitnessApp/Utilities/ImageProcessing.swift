import UIKit

/// Fotoğrafları saklamadan önce küçültür ve JPEG'e çevirir.
/// Telefon fotoğrafları 5–10 MB olabildiği için tam boy en uzun kenarda 2048 px'e,
/// ızgara önizlemesi 400 px'e indirilir. Yönlendirme (dik/yatay) çizim sırasında düzeltilir.
enum ImageProcessing {

    struct Prepared {
        let full: Data
        let thumbnail: Data
    }

    static func prepare(data: Data) -> Prepared? {
        guard let image = UIImage(data: data) else { return nil }
        return prepare(image: image)
    }

    static func prepare(image: UIImage) -> Prepared? {
        guard
            let full = resized(image, maxDimension: 2048).jpegData(compressionQuality: 0.85),
            let thumbnail = resized(image, maxDimension: 400).jpegData(compressionQuality: 0.75)
        else { return nil }
        return Prepared(full: full, thumbnail: thumbnail)
    }

    static func resized(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > 0 else { return image }
        let scale = longest > maxDimension ? maxDimension / longest : 1
        let target = CGSize(
            width: (size.width * scale).rounded(),
            height: (size.height * scale).rounded()
        )
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
