import Foundation
import SwiftData
import Security
import PDFKit

@Model final class Book {
    @Attribute(.unique) var id: UUID
    var title: String
    var pages: Int
    var page = 0
    var lastRead: Date?
    var imported = Date()
    var thumbnail: Data?
    var positionX: Double?
    var positionY: Double?
    init(id: UUID, title: String, pages: Int, thumbnail: Data?) {
        self.id = id
        self.title = title
        self.pages = pages
        self.thumbnail = thumbnail
    }
    var url: URL { BookFiles.url(id) }
}

@Model final class SavedItem {
    @Attribute(.unique) var id: UUID
    var kind: String
    var title: String
    var meaning: String
    var payload: Data
    var context: String
    var bookID: UUID
    var bookTitle: String
    var page: Int
    var added: Date
    var updated: Date
    init(_ result: LearningResult, passage: Passage, book: Book) throws {
        id = UUID()
        kind = passage.kind.rawValue
        title = result.title
        meaning = result.meaning
        payload = try JSONEncoder().encode(result)
        context = passage.context
        bookID = book.id
        bookTitle = book.title
        page = passage.page
        added = Date()
        updated = Date()
    }
    var result: LearningResult? { try? JSONDecoder().decode(LearningResult.self, from: payload) }
}

@Model final class CachedLookup {
    @Attribute(.unique) var key: String
    var payload: Data
    init(key: String, result: LearningResult) throws {
        self.key = key
        payload = try JSONEncoder().encode(result)
    }
}

enum BookFiles {
    static let directory = URL.applicationSupportDirectory.appending(path: "Books", directoryHint: .isDirectory)
    static func url(_ id: UUID) -> URL { directory.appending(path: id.uuidString + ".pdf") }

    struct ImportedPDF: Sendable {
        let id: UUID
        let title: String
        let pages: Int
        let thumbnail: Data?
    }

    static func importBook(from source: URL) throws -> ImportedPDF {
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }
        let fm = FileManager.default
        try fm.createDirectory(at: directory, withIntermediateDirectories: true)
        let id = UUID(), destination = url(id)
        do {
            try fm.copyItem(at: source, to: destination)
            guard let doc = PDFDocument(url: destination), !doc.isLocked, doc.pageCount > 0 else {
                throw ReaderError("Choose a valid, unlocked PDF.")
            }
            let cover = doc.page(at: 0)?.thumbnail(of: CGSize(width: 100, height: 140), for: .cropBox)
            return ImportedPDF(id: id, title: source.deletingPathExtension().lastPathComponent, pages: doc.pageCount, thumbnail: cover?.pngData())
        } catch {
            try? fm.removeItem(at: destination)
            throw error
        }
    }
}

enum Credential {
    private static func query(account: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "Reader.OpenAI",
         kSecAttrAccount as String: account]
    }
    static func normalized(_ raw: String) throws -> String {
        let key = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if key.rangeOfCharacter(from: .newlines) != nil {
            throw ReaderError("The API key contains an internal line break. Paste a fresh copy into Settings.")
        }
        if key.rangeOfCharacter(from: .whitespaces) != nil {
            throw ReaderError("The API key contains an internal space or tab. Paste only the key into Settings.")
        }
        guard key.utf8.allSatisfy({ (33...126).contains($0) }) else {
            throw ReaderError("The API key contains a non-ASCII or control character. Paste a fresh copy into Settings.")
        }
        return key
    }

    static func exists(account: String = "personal-api-key") throws -> Bool {
        let query = query(account: account)
        let status = SecItemCopyMatching(query as CFDictionary, nil)
        if status == errSecItemNotFound { return false }
        guard status == errSecSuccess else { throw ReaderError("Keychain check failed (OSStatus \(status)).") }
        return true
    }

    static func read(account: String = "personal-api-key") throws -> String {
        var search = query(account: account)
        search[kSecReturnData as String] = true
        var value: CFTypeRef?
        let status = SecItemCopyMatching(search as CFDictionary, &value)
        if status == errSecItemNotFound { return "" }
        guard status == errSecSuccess, let data = value as? Data, let key = String(data: data, encoding: .utf8) else {
            throw ReaderError("Keychain could not read the saved key.")
        }
        do {
            return try normalized(key)
        } catch {
            LanguageAPI.logger.error("Saved credential failed format validation before sending a request")
            throw error
        }
    }
    static func save(_ raw: String, account: String = "personal-api-key") throws {
        let query = query(account: account)
        let key = try normalized(raw)
        var status: OSStatus
        if key.isEmpty {
            status = SecItemDelete(query as CFDictionary)
            if status == errSecItemNotFound { return }
        } else {
            let fields: [String: Any] = [kSecValueData as String: Data(key.utf8), kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
            status = SecItemUpdate(query as CFDictionary, fields as CFDictionary)
            if status == errSecItemNotFound {
                status = SecItemAdd(query.merging(fields) { _, new in new } as CFDictionary, nil)
            }
        }
        guard status == errSecSuccess else { throw ReaderError("Keychain update failed (OSStatus \(status)).") }
        guard try read(account: account) == key else { throw ReaderError("Keychain verification failed. Save the key again.") }
    }
}
