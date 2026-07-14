import Foundation

struct TextClip: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let text: String
    let contentType: String
    let byteCount: Int
    let contentHash: String
    let createdAt: Date
}
