import SwiftUI
import SwiftData

struct CollectionScreen: View {
    let kind: LookupKind
    @Environment(\.modelContext) private var db
    @Query(sort: \SavedItem.added, order: .reverse) private var entries: [SavedItem]
    @Query private var books: [Book]
    @State private var search = ""
    @State private var alphabetical = false
    @State private var bookFilter: UUID?
    @State private var selecting = false
    @State private var selected = Set<UUID>()
    @State private var editing: SavedItem?
    @State private var deleting: SavedItem?
    @State private var route: ReadingRoute?
    @State private var problem: String?

    private var all: [SavedItem] { entries.filter { $0.kind == kind.rawValue } }
    private var sources: [SavedItem] {
        var seen = Set<UUID>()
        return all.filter { seen.insert($0.bookID).inserted }.sorted { $0.bookTitle < $1.bookTitle }
    }
    private var matches: [SavedItem] {
        let filtered = all.filter { item in
            (bookFilter == nil || bookFilter == item.bookID) &&
            (search.isEmpty || item.title.localizedCaseInsensitiveContains(search) || item.meaning.localizedCaseInsensitiveContains(search))
        }
        return alphabetical ? filtered.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending } : filtered
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(matches) { item in
                    if selecting {
                        Button {
                            if selected.contains(item.id) { selected.remove(item.id) } else { selected.insert(item.id) }
                        } label: {
                            HStack {
                                Image(systemName: selected.contains(item.id) ? "checkmark.circle.fill" : "circle")
                                label(item)
                            }
                        }
                    } else {
                        DisclosureGroup {
                            if let result = item.result { ResultDetails(result: result) }
                            if !item.context.isEmpty { Text(item.context).italic().padding(.vertical, 4) }
                            Text("\(item.bookTitle) · p. \(item.page) · \(item.added.formatted(date: .abbreviated, time: .omitted))").font(.caption)
                            HStack {
                                Button("Edit") { editing = item }
                                if let book = books.first(where: { $0.id == item.bookID }) {
                                    Button("Open page \(item.page)") { route = ReadingRoute(book: book, page: item.page - 1) }
                                }
                                Spacer()
                                Button("Delete", role: .destructive) { deleting = item }
                            }.buttonStyle(.borderless).padding(.vertical, 6)
                        } label: { label(item) }
                    }
                }
            }
            .overlay {
                if matches.isEmpty { ContentUnavailableView("No \(kind == .word ? "words" : "sentences") found", systemImage: "bookmark", description: Text(all.isEmpty ? "Save an entry from the reader to find it here." : "Try another search or source book.")) }
            }
            .navigationTitle(kind == .word ? "Vocabulary" : "Sentences")
            .searchable(text: $search, prompt: "Search English or Chinese")
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    Menu("Sort and filter", systemImage: "line.3.horizontal.decrease.circle") {
                        Picker("Order", selection: $alphabetical) {
                            Text("Newest first").tag(false)
                            Text("Alphabetical").tag(true)
                        }
                        Picker("Source book", selection: $bookFilter) {
                            Text("All books").tag(nil as UUID?)
                            ForEach(sources) { Text($0.bookTitle).tag(Optional($0.bookID)) }
                        }
                    }
                    Button(selecting ? "Done" : "Select") { selecting.toggle(); selected.removeAll() }
                    ExportControls(kind: kind, items: selecting ? matches.filter { selected.contains($0.id) } : matches)
                }
            }
            .sheet(item: $editing) { EditEntry(item: $0) }
            .fullScreenCover(item: $route) { ReaderScreen(route: $0) }
            .alert("Delete this entry?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })) {
                Button("Delete", role: .destructive) {
                    if let deleting {
                        db.delete(deleting)
                        do { try db.save() } catch { db.rollback(); problem = error.localizedDescription }
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
            .readerAlert($problem)
        }
    }

    private func label(_ item: SavedItem) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(item.title).font(.headline)
            Text(item.meaning).foregroundStyle(.secondary).lineLimit(2)
        }.padding(.vertical, 4)
    }
}

private struct EditEntry: View {
    let item: SavedItem
    @Environment(\.modelContext) private var db
    @Environment(\.dismiss) private var dismiss
    @State private var fields: [String: String] = [:]
    @State private var problem: String?
    private var kind: LookupKind { LookupKind(rawValue: item.kind) ?? .word }
    private let labels = ["word": "Word", "baseWord": "Base form", "partOfSpeech": "Part of speech",
                          "pronunciationUS": "American IPA", "pronunciationUK": "British IPA", "chineseMeaning": "Chinese meaning",
                          "englishDefinition": "English definition", "exampleSentence": "Example", "exampleTranslation": "Example translation",
                          "originalText": "Original English", "chineseTranslation": "Chinese translation"]

    var body: some View {
        NavigationStack {
            Form {
                ForEach(kind.fields, id: \.self) { field in
                    Section(labels[field] ?? field) {
                        TextField(labels[field] ?? field, text: Binding(get: { fields[field] ?? "" }, set: { fields[field] = $0 }), axis: .vertical)
                    }
                }
            }
            .navigationTitle("Edit entry")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { persist() }.disabled(kind.fields.contains { (fields[$0] ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })
                }
            }
            .onAppear {
                do {
                    let encoder = JSONEncoder()
                    let data: Data
                    if let def = item.result?.definition { data = try encoder.encode(def) }
                    else if let translation = item.result?.translation { data = try encoder.encode(translation) }
                    else { throw ReaderError("Could not read the saved entry.") }
                    fields = try JSONDecoder().decode([String: String].self, from: data)
                } catch { problem = error.localizedDescription }
            }
            .readerAlert($problem)
        }
    }
    private func persist() {
        do {
            let data = try JSONEncoder().encode(fields), decoder = JSONDecoder()
            let result: LearningResult
            if kind == .word { result = LearningResult(definition: try decoder.decode(Definition.self, from: data)) }
            else { result = LearningResult(translation: try decoder.decode(Translation.self, from: data)) }
            item.payload = try JSONEncoder().encode(result)
            item.title = result.title
            item.meaning = result.meaning
            item.updated = Date()
            try db.save()
            dismiss()
        } catch { db.rollback(); problem = error.localizedDescription }
    }
}
