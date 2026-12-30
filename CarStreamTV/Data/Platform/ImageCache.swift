import ImageIO
import UIKit

/// Downloads, shrinks and keeps channel logos and posters.
actor ImageCache {
    private let memoryCache = NSCache<NSString, UIImage>()
    private let diskDirectory: URL
    private let session: URLSession

    init() {
        memoryCache.countLimit = 180
        memoryCache.totalCostLimit = 40 * 1024 * 1024 // 40 MB max in-memory image cache
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        diskDirectory = caches.appendingPathComponent("CarStreamTVImageCache", isDirectory: true)
        try? FileManager.default.createDirectory(at: diskDirectory, withIntermediateDirectories: true)

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10
        config.httpMaximumConnectionsPerHost = 6
        self.session = URLSession(configuration: config)
    }

    func image(for url: URL, targetSize: CGSize? = nil, scale: CGFloat = 2.0) async -> UIImage? {
        let maxPixel = Int(max(targetSize?.width ?? 180, targetSize?.height ?? 180) * scale)
        let cacheKey = "\(url.absoluteString)_\(maxPixel)" as NSString
        if let cached = memoryCache.object(forKey: cacheKey) {
            return cached
        }

        let fileURL = diskDirectory.appendingPathComponent(stableFileName(for: url.absoluteString))
        var rawData: Data?
        if let diskData = try? Data(contentsOf: fileURL) {
            rawData = diskData
        } else if let (fetched, response) = try? await session.data(from: url),
                  (response as? HTTPURLResponse)?.statusCode ?? 200 < 400,
                  fetched.count < 15 * 1024 * 1024 {
            rawData = fetched
            try? fetched.write(to: fileURL)
        }

        guard let data = rawData else { return nil }
        guard let finalImage = downsample(data: data, maxPixelSize: max(maxPixel, 96), scale: scale) else {
            return nil
        }
        let cost = Int(finalImage.size.width * finalImage.size.height * scale * scale * 4)
        memoryCache.setObject(finalImage, forKey: cacheKey, cost: cost)
        return finalImage
    }

    func clearCache() {
        memoryCache.removeAllObjects()
        try? FileManager.default.removeItem(at: diskDirectory)
        try? FileManager.default.createDirectory(at: diskDirectory, withIntermediateDirectories: true)
    }

    private func downsample(data: Data, maxPixelSize: Int, scale: CGFloat) -> UIImage? {
        let sourceOptions: [CFString: Any] = [kCGImageSourceShouldCache: false]
        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions as CFDictionary) else {
            return nil
        }
        let downsampleOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, downsampleOptions as CFDictionary) else {
            return nil
        }
        return UIImage(cgImage: cgImage, scale: scale, orientation: .up)
    }

    private func stableFileName(for key: String) -> String {
        var hash: UInt64 = 5381
        for byte in key.utf8 {
            hash = ((hash << 5) &+ hash) &+ UInt64(byte)
        }
        return String(format: "%016llx.img", hash)
    }
}
