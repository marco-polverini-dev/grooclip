import AppKit
import Combine
import CryptoKit
import Foundation

@MainActor
final class HistoryStore: ObservableObject {
    static let maximumTextCount = 10
    static let maximumImageCount = 5

    @Published private(set) var texts: [TextClip] = []
    @Published private(set) var images: [ImageClip] = []
    @Published private(set) var thumbnails: [UUID: NSImage] = [:]
    @Published private(set) var copiedItemID: UUID?
    @Published var isPaused = false
    @Published var errorMessage: String?

    var onInternalPasteboardWrite: ((Int) -> Void)?
    var onPauseChanged: ((Bool) -> Void)?

    private let storage: SessionStorage
    private let pasteboard: PasteboardClient
    private let imageProcessor: ImageProcessor
    private let now: () -> Date
    private var pendingCaptures: [PasteboardContent] = []
    private var isProcessingCaptures = false

    init(
        storage: SessionStorage,
        pasteboard: PasteboardClient,
        imageProcessor: ImageProcessor = ImageProcessor(),
        now: @escaping () -> Date = Date.init
    ) {
        self.storage = storage
        self.pasteboard = pasteboard
        self.imageProcessor = imageProcessor
        self.now = now
    }

    func enqueue(_ content: PasteboardContent) {
        pendingCaptures.append(content)
        guard !isProcessingCaptures else { return }
        isProcessingCaptures = true
        Task { await processCaptureQueue() }
    }

    func capture(_ content: PasteboardContent) async {
        switch content {
        case let .text(value, contentType):
            await captureText(value, contentType: contentType)
        case let .image(data, contentType):
            await captureImage(data, contentType: contentType)
        }
    }

    func togglePause() {
        isPaused.toggle()
        onPauseChanged?(isPaused)
    }

    @discardableResult
    func copyText(id: UUID) -> Bool {
        guard let clip = texts.first(where: { $0.id == id }) else { return false }
        let changeCount = pasteboard.writeText(clip.text)
        onInternalPasteboardWrite?(changeCount)
        showCopyFeedback(for: id)
        return true
    }

    @discardableResult
    func copyImage(id: UUID) async -> Bool {
        guard let clip = images.first(where: { $0.id == id }) else { return false }
        do {
            let data = try await storage.loadImage(relativePath: clip.imageRelativePath)
            let changeCount = pasteboard.writeImage(data, contentType: clip.contentType)
            onInternalPasteboardWrite?(changeCount)
            showCopyFeedback(for: id)
            return true
        } catch {
            presentStorageError()
            return false
        }
    }

    func deleteText(id: UUID) async {
        let proposedTexts = texts.filter { $0.id != id }
        guard proposedTexts.count != texts.count else { return }
        do {
            try await storage.saveHistory(ClipboardHistory(texts: proposedTexts, images: images))
            texts = proposedTexts
        } catch {
            presentStorageError()
        }
    }

    func deleteImage(id: UUID) async {
        guard let removed = images.first(where: { $0.id == id }) else { return }
        let proposedImages = images.filter { $0.id != id }
        do {
            try await storage.saveHistory(ClipboardHistory(texts: texts, images: proposedImages))
            images = proposedImages
            thumbnails[id] = nil
            try await storage.deleteImage(relativePath: removed.imageRelativePath)
        } catch {
            presentStorageError()
        }
    }

    func clearAll() async {
        do {
            try await storage.saveHistory(.empty)
            texts = []
            images = []
            thumbnails = [:]
            try await storage.clearImages()
        } catch {
            presentStorageError()
        }
    }

    func thumbnail(for id: UUID) -> NSImage? {
        thumbnails[id]
    }

    private func processCaptureQueue() async {
        while !pendingCaptures.isEmpty {
            let content = pendingCaptures.removeFirst()
            await capture(content)
        }
        isProcessingCaptures = false
    }

    private func captureText(_ value: String, contentType: String) async {
        guard !value.isEmpty else { return }
        let data = Data(value.utf8)
        let hash = await imageProcessor.hash(data)
        var proposedTexts = texts.filter { $0.contentHash != hash }

        let clip: TextClip
        if let existing = texts.first(where: { $0.contentHash == hash }) {
            clip = TextClip(
                id: existing.id,
                text: existing.text,
                contentType: existing.contentType,
                byteCount: existing.byteCount,
                contentHash: existing.contentHash,
                createdAt: now()
            )
        } else {
            clip = TextClip(
                id: UUID(),
                text: value,
                contentType: contentType,
                byteCount: data.count,
                contentHash: hash,
                createdAt: now()
            )
        }
        proposedTexts.insert(clip, at: 0)
        proposedTexts = Array(proposedTexts.prefix(Self.maximumTextCount))

        do {
            try await storage.saveHistory(ClipboardHistory(texts: proposedTexts, images: images))
            texts = proposedTexts
        } catch {
            presentStorageError()
        }
    }

    private func captureImage(_ data: Data, contentType: String) async {
        guard !data.isEmpty else { return }
        do {
            let processed = try await imageProcessor.process(data)
            if let existing = images.first(where: { $0.contentHash == processed.contentHash }) {
                var proposedImages = images.filter { $0.id != existing.id }
                let promoted = ImageClip(
                    id: existing.id,
                    imageRelativePath: existing.imageRelativePath,
                    contentType: existing.contentType,
                    byteCount: existing.byteCount,
                    pixelWidth: existing.pixelWidth,
                    pixelHeight: existing.pixelHeight,
                    contentHash: existing.contentHash,
                    createdAt: now()
                )
                proposedImages.insert(promoted, at: 0)
                try await storage.saveHistory(ClipboardHistory(texts: texts, images: proposedImages))
                images = proposedImages
                return
            }

            let id = UUID()
            let relativePath = try await storage.storeImage(data, id: id)
            let clip = ImageClip(
                id: id,
                imageRelativePath: relativePath,
                contentType: contentType,
                byteCount: data.count,
                pixelWidth: processed.pixelWidth,
                pixelHeight: processed.pixelHeight,
                contentHash: processed.contentHash,
                createdAt: now()
            )
            var proposedImages = images
            proposedImages.insert(clip, at: 0)
            let evicted = proposedImages.count > Self.maximumImageCount ? proposedImages.removeLast() : nil

            do {
                try await storage.saveHistory(ClipboardHistory(texts: texts, images: proposedImages))
            } catch {
                try? await storage.deleteImage(relativePath: relativePath)
                throw error
            }

            images = proposedImages
            thumbnails[id] = ThumbnailService.image(from: processed.thumbnailData)
            if let evicted {
                try await storage.deleteImage(relativePath: evicted.imageRelativePath)
                thumbnails[evicted.id] = nil
            }
        } catch {
            presentStorageError()
        }
    }

    private func showCopyFeedback(for id: UUID) {
        copiedItemID = id
        Task {
            try? await Task.sleep(for: .seconds(0.8))
            guard copiedItemID == id else { return }
            copiedItemID = nil
        }
    }

    private func presentStorageError() {
        errorMessage = String(localized: "Impossibile aggiornare la cronologia. Riprova.")
    }
}
