import Foundation
import Testing
@testable import Grooclip

@Suite("HistoryStore", .serialized)
@MainActor
struct HistoryStoreTests {
    @Test("Text history stays at ten without touching images")
    func textLimitIsIndependent() async throws {
        let context = try await makeContext()
        defer { context.cleanup() }
        await context.store.capture(.image(data: try makePNG(variant: 1), contentType: "public.png"))

        for index in 0...10 {
            await context.store.capture(.text(value: "testo-\(index)", contentType: "public.utf8-plain-text"))
        }

        #expect(context.store.texts.count == 10)
        #expect(context.store.texts.first?.text == "testo-10")
        #expect(!context.store.texts.contains(where: { $0.text == "testo-0" }))
        #expect(context.store.images.count == 1)
    }

    @Test("Image history stays at five and deletes the evicted file")
    func imageLimitDeletesFile() async throws {
        let context = try await makeContext()
        defer { context.cleanup() }
        await context.store.capture(.text(value: "resta", contentType: "public.utf8-plain-text"))
        await context.store.capture(.image(data: try makePNG(variant: 1), contentType: "public.png"))
        let firstPath = try #require(context.store.images.first?.imageRelativePath)

        for variant in 2...6 {
            await context.store.capture(.image(data: try makePNG(variant: UInt8(variant)), contentType: "public.png"))
        }

        #expect(context.store.images.count == 5)
        #expect(context.store.texts.map(\.text) == ["resta"])
        #expect(try await !context.storage.imageFileExists(relativePath: firstPath))
    }

    @Test("A duplicate is promoted without creating another item")
    func deduplication() async throws {
        var clock = Date(timeIntervalSince1970: 10)
        let context = try await makeContext(now: { clock })
        defer { context.cleanup() }
        await context.store.capture(.text(value: "uno", contentType: "public.utf8-plain-text"))
        await context.store.capture(.text(value: "due", contentType: "public.utf8-plain-text"))
        let originalID = try #require(context.store.texts.last?.id)
        clock = Date(timeIntervalSince1970: 20)

        await context.store.capture(.text(value: "uno", contentType: "public.utf8-plain-text"))

        #expect(context.store.texts.count == 2)
        #expect(context.store.texts.first?.id == originalID)
        #expect(context.store.texts.first?.createdAt == clock)
    }

    @Test("Copy writes to pasteboard and reports the internal change")
    func copyText() async throws {
        let context = try await makeContext()
        defer { context.cleanup() }
        await context.store.capture(.text(value: "da copiare", contentType: "public.utf8-plain-text"))
        let id = try #require(context.store.texts.first?.id)
        var internalChangeCount: Int?
        context.store.onInternalPasteboardWrite = { internalChangeCount = $0 }

        let copied = context.store.copyText(id: id)

        #expect(copied)
        #expect(context.pasteboard.writtenText == "da copiare")
        #expect(internalChangeCount == context.pasteboard.changeCount)
    }

    @Test("Single deletion and clear remove metadata and files")
    func deletionAndClear() async throws {
        let context = try await makeContext()
        defer { context.cleanup() }
        await context.store.capture(.text(value: "testo", contentType: "public.utf8-plain-text"))
        await context.store.capture(.image(data: try makePNG(variant: 20), contentType: "public.png"))
        let image = try #require(context.store.images.first)

        await context.store.deleteImage(id: image.id)

        #expect(context.store.images.isEmpty)
        #expect(try await !context.storage.imageFileExists(relativePath: image.imageRelativePath))
        #expect(context.store.texts.count == 1)

        await context.store.clearAll()

        #expect(context.store.texts.isEmpty)
        #expect(context.store.images.isEmpty)
        #expect(try await context.storage.loadHistory() == .empty)
    }

    private func makeContext(now: @escaping () -> Date = Date.init) async throws -> TestContext {
        let base = try makeTemporaryDirectory()
        let storage = SessionStorage(baseDirectory: base)
        try await storage.startFreshSession()
        let pasteboard = FakePasteboardClient()
        let store = HistoryStore(storage: storage, pasteboard: pasteboard, now: now)
        return TestContext(base: base, storage: storage, pasteboard: pasteboard, store: store)
    }
}

@MainActor
private struct TestContext {
    let base: URL
    let storage: SessionStorage
    let pasteboard: FakePasteboardClient
    let store: HistoryStore

    func cleanup() {
        try? FileManager.default.removeItem(at: base)
    }
}
