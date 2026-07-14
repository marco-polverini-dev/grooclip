import Foundation

enum PasteboardContent: Equatable, Sendable {
    case text(value: String, contentType: String)
    case image(data: Data, contentType: String)
}

@MainActor
protocol PasteboardClient: AnyObject {
    var changeCount: Int { get }

    func readContent() -> PasteboardContent?
    @discardableResult func writeText(_ text: String) -> Int
    @discardableResult func writeImage(_ data: Data, contentType: String) -> Int
}
