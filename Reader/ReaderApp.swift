import SwiftUI
import SwiftData
import AVFoundation

@main struct ReaderApp: App {
    @AppStorage("appearance") private var appearance = "System"

    var body: some Scene {
        WindowGroup {
            TabView {
                LibraryScreen().tabItem { Label("Library", systemImage: "books.vertical") }
                CollectionScreen(kind: .word).tabItem { Label("Vocabulary", systemImage: "character.book.closed") }
                CollectionScreen(kind: .sentence).tabItem { Label("Sentences", systemImage: "text.quote") }
                SettingsScreen().tabItem { Label("Settings", systemImage: "gearshape") }
            }
            .tint(Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? .systemMint : UIColor(red: 0.16, green: 0.275, blue: 0.216, alpha: 1) }))
            .preferredColorScheme(appearance == "System" ? nil : (appearance == "Dark" ? .dark : .light))
        }
        .modelContainer(for: [Book.self, SavedItem.self, CachedLookup.self])
    }
}

extension View {
    func readerAlert(_ message: Binding<String?>) -> some View {
        alert("Reader", isPresented: Binding(get: { message.wrappedValue != nil }, set: { if !$0 { message.wrappedValue = nil } })) {
            Button("OK") { message.wrappedValue = nil }
        } message: { Text(message.wrappedValue ?? "") }
    }
}

enum Speech {
    private static let speaker = AVSpeechSynthesizer()
    static func play(_ text: String, accent: String) {
        speaker.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: accent)
        speaker.speak(utterance)
    }
}

struct ResultDetails: View {
    let result: LearningResult
    @AppStorage("accent") private var accent = "en-US"

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                if let d = result.definition {
                    Text("\(d.baseWord) · \(d.partOfSpeech) · \(accent == "en-US" ? d.pronunciationUS : d.pronunciationUK)")
                        .foregroundStyle(.secondary)
                }
                Button("Listen", systemImage: "speaker.wave.2") { Speech.play(result.title, accent: accent) }.buttonStyle(.borderless)
            }
            Text(result.meaning).font(.headline)
            if let d = result.definition {
                Text(d.englishDefinition)
                Divider()
                Text(d.exampleSentence).italic()
                Text(d.exampleTranslation).foregroundStyle(.secondary)
            }
        }.textSelection(.enabled)
    }
}
