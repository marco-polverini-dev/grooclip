import Foundation

struct ClipboardHistory: Codable, Equatable, Sendable {
    var texts: [TextClip]
    var images: [ImageClip]

    static let empty = ClipboardHistory(texts: [], images: [])
}
