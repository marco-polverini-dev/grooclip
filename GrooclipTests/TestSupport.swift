import AppKit
import Foundation
@testable import Grooclip

@MainActor
final class FakePasteboardClient: PasteboardClient {
    private(set) var changeCount = 0
    private(set) var writtenText: String?
    private(set) var writtenImage: Data?
    private var content: PasteboardContent?

    func simulate(_ content: PasteboardContent) {
        self.content = content
        changeCount += 1
    }

    func readContent() -> PasteboardContent? {
        content
    }

    func writeText(_ text: String) -> Int {
        writtenText = text
        content = .text(value: text, contentType: "public.utf8-plain-text")
        changeCount += 1
        return changeCount
    }

    func writeImage(_ data: Data, contentType: String) -> Int {
        writtenImage = data
        content = .image(data: data, contentType: contentType)
        changeCount += 1
        return changeCount
    }
}

func makeTemporaryDirectory() throws -> URL {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("GrooclipTests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    return directory
}

@MainActor
func makePNG(variant: UInt8) throws -> Data {
    guard let representation = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: 2,
        pixelsHigh: 2,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        throw CocoaError(.coderInvalidValue)
    }

    representation.setColor(
        NSColor(
            calibratedRed: CGFloat(variant) / 255,
            green: 0.2,
            blue: 0.4,
            alpha: 1
        ),
        atX: 0,
        y: 0
    )
    guard let data = representation.representation(using: .png, properties: [:]) else {
        throw CocoaError(.fileWriteUnknown)
    }
    return data
}
