import AppKit
import Foundation

@MainActor
enum ThumbnailService {
    static func image(from data: Data) -> NSImage? {
        NSImage(data: data)
    }
}
