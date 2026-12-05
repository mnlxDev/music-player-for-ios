import UIKit
import AVFoundation
import MediaPlayer
import ImageIO

/// Carrega e guarda em cache as capas das faixas.
actor ArtworkLoader {
    static let shared = ArtworkLoader()

    private let cache = NSCache<NSString, UIImage>()
    private var missing = Set<String>()

    init() {
        cache.countLimit = 50
    }

    func image(for track: Track) async -> UIImage? {
        let key = track.id as NSString
        if let cached = cache.object(forKey: key) { return cached }
        if missing.contains(track.id) { return nil }

        let result: UIImage?
        switch track.source {
        case .mediaLibrary(let persistentID):
            result = Self.mediaLibraryArtwork(persistentID)
        case .file:
            result = await Self.fileArtwork(track.url)
        }

        if let result {
            cache.setObject(result, forKey: key)
        } else {
            missing.insert(track.id)
        }
        return result
    }

    private static func mediaLibraryArtwork(_ persistentID: UInt64) -> UIImage? {
        let query = MPMediaQuery.songs()
        query.addFilterPredicate(
            MPMediaPropertyPredicate(value: NSNumber(value: persistentID),
                                     forProperty: MPMediaItemPropertyPersistentID)
        )
        return query.items?.first?.artwork?.image(at: CGSize(width: 700, height: 700))
    }

    private static func fileArtwork(_ url: URL) async -> UIImage? {
        let asset = AVURLAsset(url: url)
        guard let metadata = try? await asset.load(.commonMetadata) else { return nil }
        let items = AVMetadataItem.metadataItems(from: metadata,
                                                 filteredByIdentifier: .commonIdentifierArtwork)
        guard let item = items.first,
              let data = try? await item.load(.dataValue) else { return nil }
        return downsample(data, maxPixel: 700)
    }

    private static func downsample(_ data: Data, maxPixel: CGFloat) -> UIImage? {
        let sourceOptions: [CFString: Any] = [kCGImageSourceShouldCache: false]
        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions as CFDictionary) else {
            return nil
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: Int(maxPixel)
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }
}
