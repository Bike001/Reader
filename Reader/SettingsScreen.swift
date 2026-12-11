import SwiftUI
import SwiftData

struct SettingsScreen: View {
    @Environment(\.modelContext) private var db
    @AppStorage("accent") private var accent = "en-US"
    @AppStorage("model") private var model = LanguageAPI.defaultModel
    @AppStorage("appearance") private var appearance = "System"
    @Query private var books: [Book]
    @Query(sort: \SavedItem.added, order: .reverse) private var items: [SavedItem]
    @Query private var cache: [CachedLookup]
    @State private var key = ""
    @State private var keyStored = false
    @State private var testing = false
    @State private var clearing = false
    @State private var feedback: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField(keyStored ? "Enter replacement API key" : "OpenAI API key", text: $key)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    Button("Save key") {
                        do {
                            try Credential.save(key)
                            key = ""
                            keyStored = true
                            feedback = "API key saved in Keychain."
                        } catch { feedback = error.localizedDescription }
                    }.disabled(key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if keyStored {
                        Button("Remove key", role: .destructive) {
                            do { try Credential.save(""); keyStored = false; key = "" } catch { feedback = error.localizedDescription }
                        }
                    }
                    LabeledContent("Model") {
                        TextField("Model ID", text: $model).textInputAutocapitalization(.never).autocorrectionDisabled().multilineTextAlignment(.trailing)
                    }
                    Button(testing ? "Testing…" : "Test saved connection") { test() }.disabled(testing || !keyStored)
                } header: { Text("OpenAI") } footer: {
                    Text("New lookups send the selected text and its nearby context to OpenAI. The connection test sends a short sample using the configured model.")
                }
                Section("Reading") {
                    Picker("Pronunciation", selection: $accent) {
                        Text("American English").tag("en-US")
                        Text("British English").tag("en-GB")
                    }
                    Picker("Appearance", selection: $appearance) {
                        ForEach(["System", "Light", "Dark"], id: \.self) { Text($0) }
                    }
                }
                Section("Export all") {
                    ExportControls(kind: .word, items: items.filter { $0.kind == "word" })
                    ExportControls(kind: .sentence, items: items.filter { $0.kind == "sentence" })
                }
                Section("Local storage") {
                    LabeledContent("PDFs", value: "\(books.count)")
                    LabeledContent("PDF storage", value: ByteCountFormatter.string(fromByteCount: pdfBytes, countStyle: .file))
                    LabeledContent("Saved entries", value: "\(items.count)")
                    LabeledContent("Cached lookups", value: "\(cache.count)")
                    Button("Clear lookup cache", role: .destructive) { clearing = true }.disabled(cache.isEmpty)
                }
            }
            .navigationTitle("Settings")
            .onAppear {
                do { keyStored = try Credential.exists() } catch { feedback = error.localizedDescription }
            }
            .alert("Clear cached lookups?", isPresented: $clearing) {
                Button("Clear cache", role: .destructive) {
                    do { try db.delete(model: CachedLookup.self); try db.save() } catch { db.rollback(); feedback = error.localizedDescription }
                }
                Button("Cancel", role: .cancel) {}
            } message: { Text("Saved words and sentences will stay in your collection.") }
            .readerAlert($feedback)
        }
    }
    private var pdfBytes: Int64 {
        books.reduce(0) { total, book in
            total + Int64((try? book.url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
    }
    private func test() {
        testing = true
        Task { @MainActor in
            defer { testing = false }
            do {
                _ = try await LanguageAPI.lookup(Passage(kind: .sentence, text: "I enjoy reading.", context: "", page: 1),
                                                 model: model, accent: accent, key: Credential.read())
                feedback = "Connection successful."
            } catch { feedback = error.localizedDescription }
        }
    }
}
