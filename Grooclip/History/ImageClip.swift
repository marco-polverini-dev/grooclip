import Foundation

struct ImageClip: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let imageRelativePath: String
    let contentType: String
    let byteCount: Int
    let pixelWidth: Int
    let pixelHeight: Int
    let contentHash: String
    let createdAt: Date
}
