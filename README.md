# Reader for iPad

Reader opens local PDFs and helps English learners read in context. Tap an English word for a bilingual dictionary card. Select a sentence or paragraph for a Simplified Chinese translation. Both use a draggable panel at the bottom of the reader.

## Run on your iPad

1. Open `Reader.xcodeproj` in Xcode 16 or later on a Mac. The app targets iPadOS 17 or later and uses Apple frameworks without third-party packages.
2. In the Reader app target, open **Signing & Capabilities**, choose your personal development team and set a unique bundle identifier.
3. Connect and select your iPad as the run destination, then choose **Product → Run**. An iPad simulator also works for development.
4. In Reader **Settings**, enter your OpenAI API key, tap **Save key**, then **Test saved connection**. The test makes a small translation request. You can import and read PDFs before configuring a key.
5. In **Library**, tap **Import PDF**. Choose a book with selectable English text from Files.

## Reading and review

- Tap a word. The card shows its meaning in the current sentence, English definition, pronunciation and translated example. **Listen** uses your accent preference. Drag or tap the handle to change the panel height.
- Long-press the text and adjust the native selection handles. Choose **Translate in Reader** or **Save sentence** where the PDF edit menu exposes these actions. The buttons beneath the PDF offer the same actions for the active selection.
- The page indicator jumps to a page. The magnifying glass finds the next occurrence, wrapping to the first match. Closing the reader or putting the app in the background saves the current PDF destination.
- **Vocabulary** and **Sentences** support search in English or Chinese, newest or alphabetical order, source-book filters, editing and source-page navigation. Long-press a book in Library to rename or delete it.
- Use the collection export menu to export matching entries, or tap **Select** to choose a subset first. Settings exports each complete collection. Both Files and sharing use UTF-8 TXT.

## Local data and API

SwiftData stores book metadata, saved entries and lookup results. Reader copies PDFs to Application Support/Books. Saved entries retain their source information when a book is deleted. The cache includes the selection, context, language, model, accent and schema version. Reading, playback with an installed voice, saved entries and previously cached lookups work offline.

The API key is saved to the device Keychain. The app sends the selected passage and limited context directly to the Responses API with storage disabled. The default model is configurable in Settings. New results require a model that supports structured text outputs and an API project with access. [OpenAI structured outputs guide](https://developers.openai.com/api/docs/guides/structured-outputs)

## Verification

In Xcode, select the **Reader** scheme and an iPad simulator, then choose **Product → Test**. The tests exercise response validation, cache identity, source preservation and Unicode export without making network requests.

For an on-device check, import a multi-page text PDF, tap several words rapidly, switch orientation with the panel open, select and save a sentence, and reopen the book. Test a previously looked-up word offline and export an edited entry to Files. An image-only page can be read and zoomed, but needs OCR for text lookup. OCR, flashcards and iCloud sync are outside this release.

The earlier browser prototype is in `Reader.html`. The native application follows the bottom-panel layout in `DESIGN.md`.
