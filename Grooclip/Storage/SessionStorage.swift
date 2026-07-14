import Foundation

enum SessionStorageError: LocalizedError, Equatable {
    case unsafeRelativePath

    var errorDescription: String? {
        switch self {
        case .unsafeRelativePath:
            return "Percorso di sessione non valido."
        }
    }
}

actor SessionStorage {
    private let fileManager: FileManager
    private let sessionDirectory: URL
    private let imagesDirectory: URL
    private let historyURL: URL
    private let cipher: SessionCipher
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(
        baseDirectory: URL? = nil,
        fileManager: FileManager = .default,
        cipher: SessionCipher = SessionCipher()
    ) {
        self.fileManager = fileManager
        let base = baseDirectory ?? fileManager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        sessionDirectory = base.appendingPathComponent("Grooclip/session", isDirectory: true)
        imagesDirectory = sessionDirectory.appendingPathComponent("images", isDirectory: true)
        historyURL = sessionDirectory.appendingPathComponent("history.json.enc", isDirectory: false)
        self.cipher = cipher

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    func startFreshSession() throws {
        if fileManager.fileExists(atPath: sessionDirectory.path) {
            try fileManager.removeItem(at: sessionDirectory)
        }
        try fileManager.createDirectory(at: imagesDirectory, withIntermediateDirectories: true)
        try saveHistory(.empty)
    }

    func saveHistory(_ history: ClipboardHistory) throws {
        let encoded = try encoder.encode(history)
        let encrypted = try cipher.encrypt(encoded)
        try encrypted.write(to: historyURL, options: [.atomic, .completeFileProtection])
    }

    func loadHistory() throws -> ClipboardHistory {
        let encrypted = try Data(contentsOf: historyURL)
        let decoded = try cipher.decrypt(encrypted)
        return try decoder.decode(ClipboardHistory.self, from: decoded)
    }

    func storeImage(_ data: Data, id: UUID) throws -> String {
        let relativePath = "images/\(id.uuidString.lowercased()).enc"
        let destination = try validatedURL(for: relativePath)
        let encrypted = try cipher.encrypt(data)
        try encrypted.write(to: destination, options: [.atomic, .completeFileProtection])
        return relativePath
    }

    func loadImage(relativePath: String) throws -> Data {
        let url = try validatedURL(for: relativePath)
        return try cipher.decrypt(Data(contentsOf: url))
    }

    func deleteImage(relativePath: String) throws {
        let url = try validatedURL(for: relativePath)
        guard fileManager.fileExists(atPath: url.path) else { return }
        try fileManager.removeItem(at: url)
    }

    func clearImages() throws {
        if fileManager.fileExists(atPath: imagesDirectory.path) {
            try fileManager.removeItem(at: imagesDirectory)
        }
        try fileManager.createDirectory(at: imagesDirectory, withIntermediateDirectories: true)
    }

    func cleanUp() throws {
        guard fileManager.fileExists(atPath: sessionDirectory.path) else { return }
        try fileManager.removeItem(at: sessionDirectory)
    }

    func imageFileExists(relativePath: String) throws -> Bool {
        fileManager.fileExists(atPath: try validatedURL(for: relativePath).path)
    }

    func sessionExists() -> Bool {
        fileManager.fileExists(atPath: sessionDirectory.path)
    }

    private func validatedURL(for relativePath: String) throws -> URL {
        let components = relativePath.split(separator: "/")
        guard components.count == 2,
              components[0] == "images",
              !components[1].contains("..") else {
            throw SessionStorageError.unsafeRelativePath
        }

        let url = sessionDirectory.appendingPathComponent(relativePath).standardizedFileURL
        guard url.path.hasPrefix(imagesDirectory.standardizedFileURL.path + "/") else {
            throw SessionStorageError.unsafeRelativePath
        }
        return url
    }
}
