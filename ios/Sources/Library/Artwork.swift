import SwiftUI
import AVFoundation
import ImageIO

private actor CoverCache {
    static let shared = CoverCache()
    private let cache = NSCache<NSString, UIImage>()
    private var absent = Set<String>()

    init() { cache.totalCostLimit = 5 * 1024 * 1024; cache.countLimit = 56 }

    func load(_ track: Track, maxPixels: Int) async -> UIImage? {
        let identity = track.syncId ?? track.id
        let key = "\(identity):\(maxPixels)" as NSString
        if let image = cache.object(forKey: key) { return image }
        guard !absent.contains(identity), !Task.isCancelled, let file = try? PlayingFile(track) else { return nil }
        defer { withExtendedLifetime(file) {} }
        let asset = AVURLAsset(url: file.url)
        guard let metadata = try? await asset.load(.commonMetadata), !Task.isCancelled else { return nil }
        guard let artwork = metadata.first(where: { $0.commonKey == .commonKeyArtwork }) else {
            if absent.count >= 512 { absent.removeAll(keepingCapacity: true) }
            absent.insert(identity)
            return nil
        }
        guard let bytes = try? await artwork.load(.dataValue), !Task.isCancelled, bytes.count <= 8 * 1024 * 1024,
              let source = CGImageSourceCreateWithData(bytes as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let image = UIImage(cgImage: cg)
        cache.setObject(image, forKey: key, cost: cg.bytesPerRow * cg.height)
        return image
    }
}

struct Artwork: View {
    @Environment(\.accessibilityReduceMotion) private var reduce
    var track: Track?
    var artist = false
    var large = false
    var grid = false
    var alternatives: [Track] = []
    @State private var cover: UIImage?

    var body: some View {
        let choices = [track].compactMap { $0 } + alternatives
        ZStack {
            if let cover {
                GeometryReader { frame in
                    Image(uiImage: cover).resizable().scaledToFill()
                        .frame(width: frame.size.width, height: frame.size.height)
                }
            } else {
                Sleeve(label: (artist ? track?.artist : track?.album) ?? "", portrait: artist)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: artist ? 1000 : large ? 18 : 10,
                                    style: artist ? .circular : .continuous))
        .accessibilityHidden(true)
        .task(id: choices.map { $0.syncId ?? $0.id }) {
            cover = nil
            let pixels = large ? 700 : grid ? 320 : 150
            for candidate in choices {
                guard !Task.isCancelled else { return }
                if let image = await CoverCache.shared.load(candidate, maxPixels: pixels), !Task.isCancelled {
                    withAnimation(reduce ? nil : .easeOut(duration: 0.14)) { cover = image }
                    return
                }
            }
        }
    }
}
