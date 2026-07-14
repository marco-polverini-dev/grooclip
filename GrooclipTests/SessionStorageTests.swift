import Foundation
import Testing
@testable import Grooclip

@Suite("SessionStorage", .serialized)
struct SessionStorageTests {
    @Test("Encrypted history and images round trip inside one session")
    func roundTrip() async throws {
        let base = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: base) }
        let storage = SessionStorage(baseDirectory: base)
        try await storage.startFreshSession()

        let text = TextClip(
            id: UUID(),
            text: "ciao",
            contentType: "public.utf8-plain-text",
            byteCount: 4,
            contentHash: "hash",
            createdAt: Date(timeIntervalSince1970: 100)
        )
        try await storage.saveHistory(ClipboardHistory(texts: [text], images: []))
        let loaded = try await storage.loadHistory()

        #expect(loaded.texts == [text])

        let imageData = Data([0, 1, 2, 3, 4])
        let relativePath = try await storage.storeImage(imageData, id: UUID())
        #expect(try await storage.loadImage(relativePath: relativePath) == imageData)
    }

    @Test("Startup removes every residue from the previous session")
    func freshStartup() async throws {
        let base = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: base) }
        let storage = SessionStorage(baseDirectory: base)
        try await storage.startFreshSession()

        let orphan = base.appendingPathComponent("Grooclip/session/images/orphan.enc")
        try Data([1, 2, 3]).write(to: orphan)
        #expect(FileManager.default.fileExists(atPath: orphan.path))

        try await storage.startFreshSession()

        #expect(!FileManager.default.fileExists(atPath: orphan.path))
        #expect(try await storage.loadHistory() == .empty)
    }

    @Test("Deleting an image removes its encrypted file")
    func imageDeletion() async throws {
        let base = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: base) }
        let storage = SessionStorage(baseDirectory: base)
        try await storage.startFreshSession()
        let path = try await storage.storeImage(Data([7, 8, 9]), id: UUID())

        try await storage.deleteImage(relativePath: path)

        #expect(try await !storage.imageFileExists(relativePath: path))
    }

    @Test("Cleanup removes the whole session directory")
    func cleanup() async throws {
        let base = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: base) }
        let storage = SessionStorage(baseDirectory: base)
        try await storage.startFreshSession()
        #expect(await storage.sessionExists())

        try await storage.cleanUp()

        #expect(await !storage.sessionExists())
    }

    @Test("Relative paths cannot escape the images directory")
    func rejectsUnsafePath() async throws {
        let base = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: base) }
        let storage = SessionStorage(baseDirectory: base)
        try await storage.startFreshSession()

        await #expect(throws: SessionStorageError.unsafeRelativePath) {
            try await storage.loadImage(relativePath: "../history.json.enc")
        }
    }
}
