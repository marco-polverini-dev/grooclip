import AppKit
import CryptoKit
import Foundation
import ImageIO

struct ProcessedImage: Sendable {
    let contentHash: String
    let pixelWidth: Int
    let pixelHeight: Int
    let thumbnailData: Data
}

actor ImageProcessor {
    func hash(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    func process(_ data: Data) throws -> ProcessedImage {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            throw CocoaError(.fileReadCorruptFile)
        }

        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let width = properties?[kCGImagePropertyPixelWidth] as? Int ?? 0
        let height = properties?[kCGImagePropertyPixelHeight] as? Int ?? 0
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: 320,
            kCGImageSourceCreateThumbnailWithTransform: true
        ]

        guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let representation = NSBitmapImageRep(cgImage: thumbnail)
        guard let thumbnailData = representation.representation(using: .png, properties: [:]) else {
            throw CocoaError(.fileWriteUnknown)
        }

        return ProcessedImage(
            contentHash: hash(data),
            pixelWidth: width,
            pixelHeight: height,
            thumbnailData: thumbnailData
        )
    }
}
