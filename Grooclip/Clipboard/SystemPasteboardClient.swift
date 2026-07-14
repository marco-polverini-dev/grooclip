import AppKit
import Foundation
import UniformTypeIdentifiers

@MainActor
final class SystemPasteboardClient: PasteboardClient {
    private let pasteboard: NSPasteboard

    init(pasteboard: NSPasteboard = .general) {
        self.pasteboard = pasteboard
    }

    var changeCount: Int {
        pasteboard.changeCount
    }

    func readContent() -> PasteboardContent? {
        if let imageContent = readImage() {
            return imageContent
        }

        guard let text = pasteboard.string(forType: .string), !text.isEmpty else {
            return nil
        }
        return .text(value: text, contentType: NSPasteboard.PasteboardType.string.rawValue)
    }

    @discardableResult
    func writeText(_ text: String) -> Int {
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        return pasteboard.changeCount
    }

    @discardableResult
    func writeImage(_ data: Data, contentType: String) -> Int {
        pasteboard.clearContents()
        let requestedType = NSPasteboard.PasteboardType(contentType)
        if !pasteboard.setData(data, forType: requestedType), let image = NSImage(data: data) {
            pasteboard.writeObjects([image])
        }
        return pasteboard.changeCount
    }

    private func readImage() -> PasteboardContent? {
        let preferredTypes: [NSPasteboard.PasteboardType] = [.png, .tiff]
        if let type = pasteboard.availableType(from: preferredTypes),
           let data = pasteboard.data(forType: type),
           NSImage(data: data) != nil {
            return .image(data: data, contentType: type.rawValue)
        }

        for type in pasteboard.types ?? [] {
            guard let uniformType = UTType(type.rawValue),
                  uniformType.conforms(to: .image),
                  uniformType != .pdf,
                  let data = pasteboard.data(forType: type),
                  NSImage(data: data) != nil else {
                continue
            }
            return .image(data: data, contentType: type.rawValue)
        }

        return nil
    }
}
