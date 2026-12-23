import SwiftUI
import AVFoundation
import ImageIO

private actor CoverCache {
    static let shared = CoverCache()
    private let cache = NSCache<NSString, UIImage>()
    private var absent = Set<String>()

    init() { cache.totalCostLimit = 5 * 1024 * 1024; cache.countLimit = 56 }

    func load(_ track: Track, maxPixels: Int) async -> UIImage? {
        let key = "\(track.id):\(maxPixels)" as NSString
        if let image = cache.object(forKey: key) { return image }
        guard !absent.contains(track.id), !Task.isCancelled, let file = try? PlayingFile(track) else { return nil }
        defer { withExtendedLifetime(file) {} }
        let asset = AVURLAsset(url: file.url)
        guard let metadata = try? await asset.load(.commonMetadata), !Task.isCancelled else { return nil }
        guard let artwork = metadata.first(where: { $0.commonKey == .commonKeyArtwork }) else {
            if absent.count >= 512 { absent.removeAll(keepingCapacity: true) }
            absent.insert(track.id)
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
    var track: Track?
    var artist = false
    var large = false
    @State private var cover: UIImage?

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color.accentInk.opacity(0.95), .indigo.opacity(0.58)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            if let cover {
                GeometryReader { frame in
                    Image(uiImage: cover).resizable().scaledToFill()
                        .frame(width: frame.size.width, height: frame.size.height)
                }
            } else {
                Image(systemName: artist ? "person.fill" : "waveform").resizable().scaledToFit()
                    .foregroundStyle(.white).scaleEffect(0.48)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: large ? 18 : 10, style: .continuous))
        .accessibilityHidden(true)
        .task(id: track?.id) {
            cover = nil
            guard let track else { return }
            let image = await CoverCache.shared.load(track, maxPixels: large ? 700 : 150)
            if !Task.isCancelled { cover = image }
        }
    }
}
