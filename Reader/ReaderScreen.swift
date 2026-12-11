import SwiftUI
import SwiftData
import PDFKit

struct ReadingRoute: Identifiable {
    let id = UUID()
    let book: Book
    var page: Int? = nil
}

struct ReaderScreen: View {
    let route: ReadingRoute
    @Environment(\.modelContext) private var db
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scene
    @AppStorage("model") private var model = LanguageAPI.defaultModel
    @AppStorage("accent") private var accent = "en-US"
    @State private var pdf = ReadingPDFView()
    @State private var passage: Passage?
    @State private var result: LearningResult?
    @State private var failure: String?
    @State private var problem: String?
    @State private var expanded = false
    @State private var saved = false
    @State private var saveWhenReady = false
    @State private var request: Task<Void, Never>?
    @State private var requestID = UUID()
    @State private var selection = false
    @State private var scanned = false
    @State private var pageInput = ""
    @State private var showPage = false
    @State private var showFind = false
    @State private var query = ""
    @State private var lastMatch: PDFSelection?
    private var book: Book { route.book }

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                VStack(spacing: 0) {
                    if scanned { Text("This page has no selectable text. You can still read and zoom.").font(.footnote).padding(6) }
                    PDFCanvas(view: pdf, book: book, startPage: route.page, lookup: load, dismissSelection: close,
                              changedPage: { page, empty in book.page = page; scanned = empty },
                              selectionChanged: { selection = $0 }, failed: { problem = $0 })
                    if selection {
                        HStack {
                            Button("Translate selection") { pdf.selectedAction?(false) }
                            Spacer()
                            Button("Save selection") { pdf.selectedAction?(true) }
                        }.padding(.horizontal).frame(minHeight: 44)
                    }
                    if let passage {
                        panel(passage).frame(height: geometry.size.height * (expanded ? 0.68 : 0.38))
                            .onAppear { revealSelection() }
                            .onChange(of: expanded) { _, _ in revealSelection() }
                    }
                }
            }
            .navigationTitle(book.title).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Library") { dismiss() } }
                ToolbarItemGroup(placement: .primaryAction) {
                    Button("\(book.page + 1) / \(book.pages)") { pageInput = "\(book.page + 1)"; showPage = true }
                    Button("Find in PDF", systemImage: "magnifyingglass") { showFind = true }
                    Menu("Reading settings", systemImage: "textformat.size") {
                        Button("Fit page") { pdf.autoScales = true }
                        Button("Zoom in") { pdf.zoomIn(nil) }
                        Button("Zoom out") { pdf.zoomOut(nil) }
                    }
                }
            }
            .alert("Go to page", isPresented: $showPage) {
                TextField("Page number", text: $pageInput).keyboardType(.numberPad)
                Button("Go") {
                    if let number = Int(pageInput), (1...book.pages).contains(number), let page = pdf.document?.page(at: number - 1) {
                        pdf.go(to: page)
                    } else { problem = "Enter a page from 1 to \(book.pages)." }
                }
                Button("Cancel", role: .cancel) {}
            }
            .alert("Find in PDF", isPresented: $showFind) {
                TextField("Search text", text: $query)
                Button("Find next") { find() }
                Button("Cancel", role: .cancel) {}
            }
            .readerAlert($problem)
        }
        .onAppear { book.lastRead = Date() }
        .onChange(of: scene) { _, phase in if phase != .active { keepPosition() } }
        .onDisappear { keepPosition(); request?.cancel() }
    }

    private func find() {
        guard !query.isEmpty, let doc = pdf.document else { return }
        let match = doc.findString(query, fromSelection: lastMatch, withOptions: .caseInsensitive)
            ?? doc.findString(query, fromSelection: nil, withOptions: .caseInsensitive)
        if let match {
            lastMatch = match
            pdf.setCurrentSelection(match, animate: false)
            pdf.go(to: match)
        } else { problem = "No matches found for “\(query)”." }
    }

    private func keepPosition() {
        if let d = pdf.currentDestination, let page = d.page, let doc = pdf.document {
            book.page = doc.index(for: page)
            book.positionX = d.point.x
            book.positionY = d.point.y
        }
        do { try db.save() } catch { problem = error.localizedDescription }
    }

    @ViewBuilder private func panel(_ passage: Passage) -> some View {
        VStack(spacing: 4) {
            Button { expanded.toggle() } label: {
                Capsule().fill(.secondary).frame(width: 42, height: 5).frame(maxWidth: .infinity).frame(height: 24).contentShape(Rectangle())
            }
            .accessibilityLabel(expanded ? "Collapse details" : "Expand details")
            .simultaneousGesture(DragGesture(minimumDistance: 12).onEnded { value in
                if value.translation.height < -20 { expanded = true }
                if value.translation.height > 20 { if expanded { expanded = false } else { close() } }
            })
            HStack {
                Text(passage.kind == .word ? "Dictionary" : "Translation").font(.caption.smallCaps()).foregroundStyle(.secondary)
                Spacer()
                Button("Close", systemImage: "xmark.circle.fill") { close() }.labelStyle(.iconOnly)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text(passage.text).font(passage.kind == .word ? .largeTitle.bold() : .title3)
                    if let result { ResultDetails(result: result) }
                    else if let failure {
                        Text(failure)
                        Button("Retry") { load(passage, saveWhenReady) }
                    } else { ProgressView("Looking up…") }
                }.frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 4)
            }
            if result != nil {
                Button(saved ? "Saved" : (passage.kind == .word ? "Save word" : "Save sentence")) { save() }
                    .buttonStyle(.borderedProminent).disabled(saved)
            }
        }
        .padding(.horizontal).padding(.bottom, 6)
        .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.13), radius: 5, y: -2)
    }

    private func revealSelection() {
        DispatchQueue.main.async {
            pdf.layoutIfNeeded()
            let highlight = passage?.kind == .word ? pdf.highlightedSelections?.first : pdf.currentSelection
            if let highlight, let page = highlight.pages.first {
                pdf.go(to: highlight.bounds(for: page), on: page)
            }
        }
    }

    private func close() {
        requestID = UUID()
        request?.cancel()
        request = nil
        passage = nil
        result = nil
        failure = nil
        saved = false
        saveWhenReady = false
        expanded = false
        pdf.clearSelection()
        pdf.highlightedSelections = []
        selection = false
    }

    private func load(_ next: Passage, _ autoSave: Bool) {
        if passage == next, failure == nil {
            if autoSave {
                saveWhenReady = true
                if result != nil && !saved { save() }
            }
            return
        }
        saveWhenReady = autoSave
        request?.cancel()
        let id = UUID()
        requestID = id
        passage = next
        saved = false
        result = nil
        failure = nil
        request = Task { @MainActor in
            do {
                let key = try next.cacheKey(model: model, accent: accent)
                let descriptor = FetchDescriptor<CachedLookup>(predicate: #Predicate { $0.key == key })
                let entry = try db.fetch(descriptor).first
                let resolved: LearningResult
                if let entry, let cached = try? JSONDecoder().decode(LearningResult.self, from: entry.payload) {
                    resolved = cached
                } else {
                    resolved = try await LanguageAPI.lookup(next, model: model, accent: accent, key: Credential.read())
                    try Task.checkCancellation()
                    guard requestID == id else { return }
                    if let entry { entry.payload = try JSONEncoder().encode(resolved) }
                    else { db.insert(try CachedLookup(key: key, result: resolved)) }
                    try db.save()
                }
                guard requestID == id, !Task.isCancelled else { return }
                result = resolved
                saved = try duplicate(resolved, next)
                if saveWhenReady && !saved { save() }
            } catch {
                if requestID == id && !Task.isCancelled { failure = error.localizedDescription }
            }
        }
    }

    private func duplicate(_ result: LearningResult, _ passage: Passage) throws -> Bool {
        let meaning = result.meaning, kind = passage.kind.rawValue
        let descriptor = FetchDescriptor<SavedItem>(predicate: #Predicate { $0.kind == kind && $0.meaning == meaning })
        return try db.fetch(descriptor).contains { $0.title.caseInsensitiveCompare(result.title) == .orderedSame }
    }

    private func save() {
        guard let result, let passage else { return }
        do {
            if try !duplicate(result, passage) {
                let entry = try SavedItem(result, passage: passage, book: book)
                db.insert(entry)
                do { try db.save() } catch { db.delete(entry); throw error }
            }
            saved = true
        } catch { problem = error.localizedDescription }
    }
}
