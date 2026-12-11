import SwiftUI
import UniformTypeIdentifiers

struct TextExport: FileDocument {
    static var readableContentTypes: [UTType] { [.plainText] }
    let data: Data
    init(_ text: String) { data = Data(text.utf8) }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

struct ShareFile: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

struct ExportControls: View {
    let kind: LookupKind
    let items: [SavedItem]
    @State private var document = TextExport("")
    @State private var exporting = false
    @State private var sharing = false
    @State private var shareURL: URL?
    @State private var problem: String?

    var filename: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return "reader_\(kind == .word ? "vocabulary" : "sentences")_\(formatter.string(from: Date())).txt"
    }

    var body: some View {
        Menu {
            Button("Save TXT to Files") { prepare(share: false) }
            Button("Share TXT") { prepare(share: true) }
        } label: { Label(kind == .word ? "Export vocabulary" : "Export sentences", systemImage: "square.and.arrow.up") }
        .fileExporter(isPresented: $exporting, document: document, contentType: .plainText, defaultFilename: filename) { result in
            if case .failure(let error) = result, (error as NSError).code != NSUserCancelledError { problem = error.localizedDescription }
        }
        .sheet(isPresented: $sharing, onDismiss: {
            if let shareURL { try? FileManager.default.removeItem(at: shareURL.deletingLastPathComponent()) }
            shareURL = nil
        }) { if let shareURL { ShareFile(url: shareURL) } }
        .readerAlert($problem)
    }

    private func prepare(share: Bool) {
        guard !items.isEmpty else { problem = "There are no entries to export."; return }
        do {
            let sections = try items.map { item in
                guard let result = item.result else { throw ReaderError("A saved entry could not be read.") }
                return result.export(context: item.context, book: item.bookTitle, page: item.page)
            }
            document = TextExport(sections.joined(separator: "\n\n———\n\n") + "\n")
            if share {
                let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                let url = folder.appending(path: filename)
                try document.data.write(to: url, options: .atomic)
                shareURL = url
                sharing = true
            } else { exporting = true }
        } catch { problem = error.localizedDescription }
    }
}
