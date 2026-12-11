import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct LibraryScreen: View {
    @Environment(\.modelContext) private var db
    @Query(sort: \Book.imported, order: .reverse) private var books: [Book]
    @State private var search = ""
    @State private var importing = false
    @State private var busy = false
    @State private var route: ReadingRoute?
    @State private var renaming: Book?
    @State private var deleting: Book?
    @State private var title = ""
    @State private var problem: String?

    private var filtered: [Book] { books.filter { search.isEmpty || $0.title.localizedCaseInsensitiveContains(search) } }

    var body: some View {
        NavigationStack {
            List {
                if search.isEmpty, let book = books.filter({ $0.lastRead != nil }).max(by: { ($0.lastRead ?? .distantPast) < ($1.lastRead ?? .distantPast) }) {
                    Section("Continue reading") { row(book) }
                }
                Section("Books") { ForEach(filtered) { book in row(book) } }
            }
            .overlay {
                if busy { ProgressView("Importing PDF…").padding().background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16)) }
                else if filtered.isEmpty {
                    ContentUnavailableView(search.isEmpty ? "Your library" : "No matching books", systemImage: "books.vertical",
                                           description: Text(search.isEmpty ? "Import a PDF from Files to start reading." : "Try another title."))
                }
            }
            .navigationTitle("Reader").searchable(text: $search, prompt: "Search books")
            .toolbar { Button("Import PDF", systemImage: "plus") { importing = true }.disabled(busy) }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.pdf]) { response in
                do { importFile(try response.get()) }
                catch { if (error as NSError).code != NSUserCancelledError { problem = error.localizedDescription } }
            }
            .fullScreenCover(item: $route) { ReaderScreen(route: $0) }
            .alert("Rename book", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
                TextField("Title", text: $title)
                Button("Rename") {
                    let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !clean.isEmpty { renaming?.title = clean; commit() }
                }
                Button("Cancel", role: .cancel) {}
            }
            .alert("Delete this book?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })) {
                Button("Delete book", role: .destructive) { if let deleting { remove(deleting) } }
                Button("Cancel", role: .cancel) {}
            } message: { Text("Saved words and sentences will stay in your collection.") }
            .readerAlert($problem)
        }
    }

    private func row(_ book: Book) -> some View {
        Button { route = ReadingRoute(book: book) } label: {
            HStack(spacing: 16) {
                if let bytes = book.thumbnail, let image = UIImage(data: bytes) {
                    Image(uiImage: image).resizable().scaledToFit().frame(width: 52, height: 74)
                } else { Image(systemName: "doc.richtext").frame(width: 52) }
                VStack(alignment: .leading, spacing: 5) {
                    Text(book.title).font(.headline)
                    Text("Page \(book.page + 1) of \(book.pages)").font(.caption)
                    ProgressView(value: book.lastRead == nil ? 0 : Double(book.page + 1), total: Double(book.pages)).frame(maxWidth: 180)
                    if let last = book.lastRead { Text("Last read \(last.formatted(date: .abbreviated, time: .omitted))").font(.caption).foregroundStyle(.secondary) }
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }.padding(.vertical, 4).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("Rename") { title = book.title; renaming = book }
            Button("Delete", role: .destructive) { deleting = book }
        }
        .swipeActions { Button("Delete", role: .destructive) { deleting = book } }
    }

    private func importFile(_ url: URL) {
        busy = true
        Task { @MainActor in
            defer { busy = false }
            do {
                let file = try await Task.detached { try BookFiles.importBook(from: url) }.value
                let book = Book(id: file.id, title: file.title, pages: file.pages, thumbnail: file.thumbnail)
                db.insert(book)
                do { try db.save() } catch {
                    db.delete(book)
                    try? FileManager.default.removeItem(at: book.url)
                    throw error
                }
            } catch { problem = error.localizedDescription }
        }
    }
    private func commit() {
        do { try db.save() } catch { db.rollback(); problem = error.localizedDescription }
    }
    private func remove(_ book: Book) {
        let url = book.url
        db.delete(book)
        do {
            try db.save()
            if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
        } catch { db.rollback(); problem = error.localizedDescription }
    }
}
