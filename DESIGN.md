# Reader — Product & Technical Design Document

**Version:** 1.0  
**Platform:** Native iPadOS  
**Project type:** Personal application  
**Development approach:** SwiftUI + PDFKit + OpenAI API  
**Status:** Proposed design

---

## 1. Project overview

Reader is a lightweight, AI-powered PDF reading application designed specifically for personal English learning.

The application allows the user to read English PDF books, instantly look up unfamiliar words, translate selected sentences, and build a personal vocabulary and sentence collection.

The primary objective is to provide an uninterrupted reading experience without switching between a PDF reader, dictionary, translator, and vocabulary application.

### 1.1 Design principles

- Reading comes first.
- Minimalist, distraction-free interface.
- Single-tap vocabulary lookup.
- All dictionary and translation results appear at the bottom of the screen.
- Context-aware English learning.
- Local-first data storage.
- Minimal development and maintenance costs.
- No unnecessary backend infrastructure.

### 1.2 Project scope

Reader is intended exclusively for personal use.

The following features are not required:

- User registration and authentication.
- Multiple-user support.
- Subscription and payment systems.
- Backend servers.
- Remote databases.
- Public App Store distribution.
- Advertisements.
- User analytics.

---

## 2. Functional requirements

| ID | Feature | Priority |
|---|---|---|
| FR-01 | Import PDF files | P0 |
| FR-02 | Display and navigate PDFs | P0 |
| FR-03 | Remember reading position | P0 |
| FR-04 | Single-tap word detection | P0 |
| FR-05 | Context-aware Chinese meaning | P0 |
| FR-06 | English definition | P0 |
| FR-07 | IPA pronunciation | P0 |
| FR-08 | Audio pronunciation | P0 |
| FR-09 | English example sentence | P0 |
| FR-10 | Selected sentence translation | P0 |
| FR-11 | Bottom dictionary panel | P0 |
| FR-12 | Save vocabulary | P0 |
| FR-13 | Save sentences and translations | P0 |
| FR-14 | Search and manage saved content | P0 |
| FR-15 | Export vocabulary and sentences as TXT | P0 |
| FR-16 | Cache AI responses locally | P0 |
| FR-17 | Dark mode | P1 |
| FR-18 | Grammar explanations | P1 |
| FR-19 | Persistent PDF highlights | P1 |
| FR-20 | OCR for scanned PDFs | P2 |
| FR-21 | Flashcard integration | P2 |
| FR-22 | iCloud synchronization | P2 |

P0: Required for the first release.  
P1: Improvements after the core application works.  
P2: Future enhancements.

---

## 3. User interface design

### 3.1 Visual design

The application should follow a minimalist Apple-native design language.

| Element | Design |
|---|---|
| Primary color | Forest green — #294637 |
| Background | Warm white — #FAF9F5 |
| Panel background | White — #FFFFFF |
| Primary text | Charcoal — #292929 |
| Secondary text | Gray — #777777 |
| Word highlight | Soft yellow — #F5D98A |
| Interface font | Apple SF Pro |
| PDF typography | Preserve original PDF typography |
| Corner radius | 16–20 points |
| Appearance | Light and dark modes |

### 3.2 Application navigation

The application contains four primary sections:

1. Library
2. Vocabulary
3. Sentences
4. Settings

The PDF reading screen is opened from the Library and occupies the available screen space.

### 3.3 Library screen

The Library displays all imported PDF books.

Required components:

- Application title.
- Import PDF button.
- Search bar.
- Continue Reading section.
- Book thumbnails.
- Book titles.
- Reading progress.
- Last opened date.

User actions:

- Import a PDF from Apple Files or iCloud Drive.
- Open an existing PDF.
- Resume reading.
- Rename a book.
- Delete a book.
- Search the library.

Imported PDF files should be copied into the application's local storage so they remain available even when the original file is moved.

### 3.4 PDF reading screen

The reading screen is the central component of Reader.

The top toolbar contains:

- Back button.
- Book title.
- Page navigation.
- Search within PDF.
- Reading settings.

The main reading area supports:

- Vertical scrolling.
- Pinch-to-zoom.
- Page navigation.
- Single-tap word lookup.
- Long-press text selection.
- Native text selection handles.
- Portrait and landscape orientations.

The original PDF layout must be preserved.

### 3.5 Bottom dictionary panel

The dictionary must always appear at the bottom of the screen.

**A side panel must not be used in either portrait or landscape orientation.**

When the user taps a word:

1. Identify the word at the tapped location.
2. Highlight the word in the PDF.
3. Extract the surrounding sentence when available.
4. Open the bottom dictionary panel.
5. Retrieve the definition from the local cache or OpenAI API.
6. Display the result.

The panel contains:

- Drag handle.
- Close button.
- Selected word.
- Base form of the word.
- IPA pronunciation.
- Audio pronunciation button.
- Part of speech.
- Chinese meaning.
- English definition.
- English example sentence.
- Chinese translation of the example.
- Save Word button.

Example dictionary content:

**composure**

/kəmˈpoʊ.ʒɚ/ · noun

Chinese meaning: 镇定；沉着；泰然自若

English definition: The state of being calm and in control of your emotions.

Example: He maintained his composure under pressure.

Translation: 他在压力下保持了镇定。

### 3.6 Bottom panel behavior

The panel should support three states.

| State | Behavior |
|---|---|
| Hidden | PDF occupies the full reading area |
| Compact | Approximately 35–40% of available screen height |
| Expanded | Approximately 65–75% of available screen height |

Panel interaction requirements:

- Automatically open when a word is tapped.
- Swipe upward to expand.
- Swipe downward to collapse or dismiss.
- Close using the close button.
- Allow scrolling within the panel.
- Allow continued interaction with the visible PDF.
- Update content when another word is tapped.
- Do not create multiple stacked dictionary panels.
- Preserve the reading position when opening or closing the panel.
- Keep the selected word visible whenever possible.
- Keep the Save Word button easily accessible.

The height percentages are initial design targets and may be adjusted after testing on the physical iPad.

### 3.7 Sentence translation

The user selects a sentence or paragraph using native PDF text selection.

The selection menu provides:

- Translate
- Copy
- Save

When Translate is selected, the bottom panel displays:

- Original English text.
- Simplified Chinese translation.
- Audio pronunciation.
- Save Sentence button.

Optional future features:

- Grammar analysis.
- Sentence structure explanation.
- Important expressions.
- Difficult vocabulary explanation.

Sentence translation uses the same bottom panel as the dictionary.

### 3.8 Vocabulary screen

The Vocabulary screen displays all saved words.

Required functionality:

- Search by English word.
- Search by Chinese meaning.
- Sort by date added.
- Sort alphabetically.
- Filter by source book.
- Expand vocabulary details.
- Edit saved definitions.
- Delete vocabulary.
- Play pronunciation.
- Navigate to the original PDF page.
- Export vocabulary.

Each vocabulary entry includes the complete dictionary result and the original reading context.

Repeated saves of the same word with the same meaning should not create unnecessary duplicates. Different meanings of the same word may be stored separately.

### 3.9 Sentences screen

The Sentences screen displays all saved sentences.

Each entry includes:

- Original English sentence.
- Chinese translation.
- Source book.
- Page number.
- Date saved.
- Optional grammar notes.

The user can search, edit, delete, export, listen to, or return to the original source of a saved sentence.

### 3.10 Settings screen

Settings contains:

- OpenAI API key configuration.
- API connection test.
- AI model configuration.
- Pronunciation preference: American or British English.
- Appearance preference.
- Export all vocabulary.
- Export all sentences.
- Clear dictionary cache.
- Storage information.

The API key must be stored securely using Apple Keychain.

---

## 4. System architecture

### 4.1 Architecture overview

Reader uses a local-first architecture.

The native iPad application handles PDF rendering, text extraction, user interaction, local persistence, and file export.

OpenAI API is used exclusively for language-related processing.

Application components:

- Presentation layer: SwiftUI.
- PDF processing layer: PDFKit.
- Language processing layer: OpenAI API.
- Persistence layer: SwiftData.
- File storage layer: FileManager.
- Security layer: Keychain.
- Audio layer: AVSpeechSynthesizer.

No dedicated backend server is required for the personal-use version.

### 4.2 Technology stack

| Component | Technology |
|---|---|
| Programming language | Swift |
| UI framework | SwiftUI |
| PDF rendering | PDFKit |
| UIKit integration | UIViewRepresentable |
| Local database | SwiftData |
| PDF storage | FileManager |
| Network requests | URLSession |
| Concurrency | Swift async/await |
| AI processing | OpenAI Responses API |
| Secure credentials | Apple Keychain |
| Text-to-speech | AVSpeechSynthesizer |
| PDF text recognition, future | Apple Vision |
| File export | SwiftUI fileExporter |
| Development environment | Xcode |
| Version control | GitHub |
| Automated testing | XCTest / Swift Testing |

Proposed minimum deployment target: iPadOS 17 or later, subject to compatibility with the user's device.

### 4.3 Application modules

**Presentation**

- LibraryView
- PDFReaderView
- BottomLookupPanel
- DictionaryView
- TranslationView
- VocabularyView
- SentencesView
- SettingsView

**Services**

- PDFService
- WordDetectionService
- ContextExtractionService
- OpenAIService
- DictionaryService
- TranslationService
- SpeechService
- ExportService

**Storage**

- BookRepository
- VocabularyRepository
- SentenceRepository
- DictionaryCache
- KeychainService
- FileStorageService

---

## 5. PDF processing design

### 5.1 PDF rendering

Use PDFKit's PDFView embedded inside SwiftUI using UIViewRepresentable.

PDFView is responsible for:

- Rendering PDF pages.
- Zooming.
- Scrolling.
- Page navigation.
- Text selection.
- Temporary word highlighting.

### 5.2 Single-tap word detection

The application must implement custom single-tap word detection.

Processing sequence:

1. Receive the tap location from a gesture recognizer.
2. Identify the PDF page at that location.
3. Convert the view coordinates into PDF page coordinates.
4. Use PDFKit word-selection APIs to identify the word.
5. Validate that the tap corresponds to an actual word.
6. Extract the surrounding sentence when possible.
7. Display a temporary highlight.
8. Initiate dictionary lookup.

The custom gesture recognizer must not interfere with:

- Pinch-to-zoom.
- Scrolling.
- Double-tap zooming.
- Long-press selection.
- Native selection handles.
- PDF hyperlinks.

Tapping blank space must not trigger a dictionary request.

### 5.3 Context extraction

The application should extract the complete sentence surrounding the selected word when possible.

If sentence boundaries cannot be reliably identified, extract a limited amount of surrounding text.

Context is important because the same word can have multiple meanings.

Example:

- Bear: 熊
- Bear the responsibility: 承担责任
- Bear the pain: 忍受痛苦

The AI service should prioritize the meaning that matches the original reading context.

### 5.4 PDF limitations

The initial version supports PDFs containing selectable text.

Scanned PDFs, image-only PDFs, and PDFs with unusual text encoding may not support reliable word detection.

OCR support is outside the initial release scope.

---

## 6. AI service design

### 6.1 Dictionary lookup

The dictionary service sends the following information to OpenAI:

- Selected word.
- Surrounding sentence.
- Target translation language.
- Pronunciation preference.

The service should request structured JSON output.

Expected response fields:

- word
- baseWord
- partOfSpeech
- pronunciationUS
- pronunciationUK
- chineseMeaning
- englishDefinition
- exampleSentence
- exampleTranslation

The English definition should be concise, accurate, and understandable to an intermediate or advanced English learner.

The example sentence should demonstrate the same meaning as the original reading context.

### 6.2 Sentence translation

Input:

- Selected English text.
- Target language: Simplified Chinese.
- Optional surrounding context.

Output:

- originalText
- chineseTranslation

Translation should prioritize natural Chinese while preserving the original meaning.

### 6.3 API response validation

Use Swift Codable models to decode structured API responses.

The application must handle:

- Invalid API keys.
- Network failures.
- API rate limits.
- Request timeouts.
- Invalid response formats.
- Empty responses.
- Service unavailability.

Failed requests should display a Retry action without interrupting PDF reading.

### 6.4 Request management

When the user taps another word before the previous request finishes:

- Cancel the previous request when possible.
- Start a new request.
- Prevent outdated responses from replacing the current dictionary result.

Only the currently selected word or sentence should control the visible panel.

### 6.5 Caching

Before calling OpenAI, check the local dictionary cache.

The cache key should include:

- Normalized word.
- Relevant context.
- Target language.
- Prompt or schema version.

A cache entry must not be reused solely because the spelling matches, since different contexts can produce different meanings.

Cached results and saved vocabulary should remain available offline.

### 6.6 API cost control

- Use a configurable, cost-efficient language model.
- Send only the selected text and necessary context.
- Do not upload complete PDF files.
- Limit response length.
- Avoid duplicate requests.
- Cache successful responses.
- Do not automatically translate entire books.

OpenAI API usage is billed separately from a ChatGPT subscription.

---

## 7. Data model design

### 7.1 Book

| Field | Type |
|---|---|
| id | UUID |
| title | String |
| author | Optional String |
| fileName | String |
| relativeFilePath | String |
| totalPages | Int |
| currentPageIndex | Int |
| readingPosition | Optional Data |
| importedAt | Date |
| lastReadAt | Date |

### 7.2 Vocabulary

| Field | Type |
|---|---|
| id | UUID |
| word | String |
| baseWord | String |
| partOfSpeech | String |
| pronunciationUS | String |
| pronunciationUK | String |
| chineseMeaning | String |
| englishDefinition | String |
| exampleSentence | String |
| exampleTranslation | String |
| originalContext | String |
| sourceBookId | Optional UUID |
| sourceBookTitle | String |
| pageNumber | Int |
| createdAt | Date |
| updatedAt | Date |

### 7.3 SavedSentence

| Field | Type |
|---|---|
| id | UUID |
| originalText | String |
| chineseTranslation | String |
| grammarNotes | Optional String |
| sourceBookId | Optional UUID |
| sourceBookTitle | String |
| pageNumber | Int |
| createdAt | Date |
| updatedAt | Date |

### 7.4 DictionaryCache

| Field | Type |
|---|---|
| id | UUID |
| cacheKey | String |
| responseData | Data |
| createdAt | Date |
| lastAccessedAt | Date |

### 7.5 Data persistence rules

- Save vocabulary and sentences using SwiftData.
- Store PDF files separately in the application directory.
- Store API credentials using Keychain.
- Save reading progress automatically.
- Deleting a PDF must not automatically delete saved vocabulary or sentences.
- Preserve source book titles even after the original PDF is deleted.
- Clearing the dictionary cache must not delete saved vocabulary.
- Use one-based page numbers for display and export, and zero-based page indexes internally.

---

## 8. Export design

### 8.1 Vocabulary export

The user can export:

- All saved vocabulary.
- Vocabulary from a specific book.
- Selected vocabulary entries.

The initial export format is UTF-8 plain text.

Default filename:

reader_vocabulary_YYYY-MM-DD.txt

Example content:

**Word:** composure

**Pronunciation:** /kəmˈpoʊ.ʒɚ/

**Part of speech:** noun

**Chinese:** 镇定；沉着

**Definition:** The state of being calm and in control of your emotions.

**Example:** He maintained his composure under pressure.

**Example translation:** 他在压力下保持了镇定。

**Original context:** She struggled to maintain her composure.

**Source:** Example Book

**Page:** 78

---

### 8.2 Sentence export

Default filename:

reader_sentences_YYYY-MM-DD.txt

Example content:

**Sentence:** He maintained his composure under pressure.

**Translation:** 他在压力下保持了镇定。

**Source:** Example Book

**Page:** 78

---

### 8.3 Export requirements

- Preserve Chinese characters and IPA symbols.
- Use UTF-8 encoding.
- Support saving to Apple Files and iCloud Drive.
- Support sharing through the native iPad share sheet.
- Do not remove local data after exporting.
- Display an appropriate message when no entries are available.

Future export formats may include CSV, TSV, JSON, and formats compatible with the existing vocabulary flashcard application.

---

## 9. Project directory structure

Reader/

- App/
  - ReaderApp.swift
  - AppConfiguration.swift
- Views/
  - Library/
  - Reader/
  - Vocabulary/
  - Sentences/
  - Settings/
  - Components/
- ViewModels/
  - LibraryViewModel.swift
  - ReaderViewModel.swift
  - VocabularyViewModel.swift
  - SentencesViewModel.swift
- Models/
  - Book.swift
  - Vocabulary.swift
  - SavedSentence.swift
  - DictionaryCache.swift
  - DictionaryResponse.swift
  - TranslationResponse.swift
- Services/
  - PDFService.swift
  - WordDetectionService.swift
  - OpenAIService.swift
  - DictionaryService.swift
  - TranslationService.swift
  - SpeechService.swift
  - ExportService.swift
- Storage/
  - FileStorageService.swift
  - KeychainService.swift
  - PersistenceController.swift
- Utilities/
  - TextNormalizer.swift
  - ContextExtractor.swift
- Resources/
- Tests/
- README.md
- DESIGN.md
- .gitignore

The directory structure should remain modular but avoid unnecessary abstractions for a single-user application.

---

## 10. Development roadmap

### Phase 1 — Project initialization

Tasks:

- Create a GitHub repository named Reader.
- Create a native SwiftUI iPadOS project in Xcode.
- Configure Git version control.
- Create the initial navigation structure.
- Configure SwiftData.
- Install the application on the physical iPad.

Acceptance criteria:

The application launches successfully on the iPad and displays the primary navigation screens.

### Phase 2 — PDF reader

Tasks:

- Implement PDF import.
- Copy imported files into local storage.
- Display PDF files using PDFKit.
- Implement scrolling and zooming.
- Display page numbers.
- Save and restore reading progress.
- Build the Library screen.

Acceptance criteria:

The user can import, open, read, close, and reopen a PDF at the previous reading position.

### Phase 3 — Word detection and bottom panel

Tasks:

- Implement single-tap word detection.
- Convert tap coordinates to PDF coordinates.
- Extract the selected word.
- Extract surrounding context.
- Implement temporary highlighting.
- Build the draggable bottom panel.
- Display mock dictionary results.
- Resolve gesture conflicts.

Acceptance criteria:

Tapping a selectable word opens the bottom panel with the correct word, without disrupting normal reading gestures.

This phase must be completed before integrating the AI service.

### Phase 4 — AI dictionary

Tasks:

- Implement Keychain storage.
- Build API key configuration.
- Implement OpenAIService.
- Configure structured dictionary responses.
- Implement response decoding.
- Connect dictionary results to the bottom panel.
- Implement pronunciation audio.
- Implement local caching.
- Handle loading and error states.

Acceptance criteria:

Tapping a word displays its contextual Chinese meaning, English definition, IPA pronunciation, and example sentence.

### Phase 5 — Sentence translation

Tasks:

- Implement native text selection.
- Add Translate and Save actions.
- Extract selected sentences and paragraphs.
- Implement the translation service.
- Display translation in the bottom panel.

Acceptance criteria:

Selecting English text and choosing Translate displays a Chinese translation without leaving the reading screen.

### Phase 6 — Vocabulary and sentence storage

Tasks:

- Implement vocabulary persistence.
- Implement sentence persistence.
- Build the Vocabulary screen.
- Build the Sentences screen.
- Implement search, sorting, editing, and deletion.
- Prevent unnecessary duplicate entries.
- Implement navigation back to source pages.

Acceptance criteria:

Saved words and sentences remain available after the application is closed and reopened.

### Phase 7 — Export

Tasks:

- Implement vocabulary TXT generation.
- Implement sentence TXT generation.
- Support UTF-8 encoding.
- Implement native file export.
- Implement book-specific and selected-entry export.

Acceptance criteria:

Exported files can be opened in Apple Files and correctly display English, Chinese, and pronunciation symbols.

### Phase 8 — Testing and refinement

Tasks:

- Test portrait and landscape layouts.
- Test bottom panel resizing.
- Test gesture interactions.
- Test large PDFs.
- Test API failures.
- Test offline reading.
- Test data persistence.
- Test export.
- Test rapid word selection.
- Improve performance and usability.

Acceptance criteria:

All P0 requirements work reliably on the user's physical iPad.

---

## 11. Testing strategy

| Test case | Expected result |
|---|---|
| Import a valid PDF | Book appears in Library |
| Import an invalid file | User-friendly error |
| Tap a selectable word | Correct word is detected |
| Tap blank space | No dictionary request |
| Tap multiple words rapidly | Latest selection is displayed |
| Pinch to zoom | No accidental dictionary lookup |
| Long-press a sentence | Native text selection works |
| Expand bottom panel | Dictionary details remain accessible |
| Dismiss bottom panel | Reading position is preserved |
| Rotate iPad | Panel remains at the bottom |
| Save a word | Complete dictionary data is persisted |
| Save the same meaning twice | No unnecessary duplicate |
| Translate a sentence | Chinese translation appears |
| Restart application | Saved data and reading position remain |
| Disable internet | PDF and saved content remain accessible |
| Use cached definition offline | Cached definition is displayed |
| Use invalid API key | Error and configuration guidance |
| Export Chinese vocabulary | UTF-8 text displays correctly |
| Delete a book | Saved vocabulary is retained |
| Open a scanned PDF | Text lookup limitation is communicated |

---

## 12. Non-functional requirements

### Performance

- Display the bottom panel immediately after detecting a word.
- Display a loading indicator while retrieving new AI results.
- Target near-instant responses for cached definitions.
- Target approximately 1–3 seconds for typical uncached dictionary requests, subject to network and API performance.
- Keep network requests asynchronous.
- Avoid blocking the reading interface.

### Security

- Store the OpenAI API key in Keychain.
- Never hardcode the API key.
- Never commit credentials to GitHub.
- Use HTTPS for API requests.
- Avoid logging credentials or unnecessary reading content.

### Privacy

- Store PDFs, vocabulary, and sentences locally.
- Send only necessary text to the AI service.
- Do not collect analytics or user tracking data.
- Do not upload complete PDF documents.

### Reliability

- Preserve saved content after application restarts.
- Handle failed API requests gracefully.
- Keep the PDF reader usable during network failures.
- Prevent stale responses from replacing current results.

### Accessibility

- Support Dynamic Type where practical.
- Provide accessible labels for icon buttons.
- Maintain sufficient color contrast.
- Use appropriate touch target sizes.

---

## 13. Deployment and maintenance

The application will initially be installed directly on the personal iPad through Xcode.

Requirements:

- Mac with Xcode.
- Compatible iPad.
- Apple account.
- OpenAI API key.
- GitHub repository.

Public App Store distribution is not required.

Free Apple development provisioning generally requires periodic re-signing, commonly every seven days. A paid Apple Developer membership is optional for longer provisioning.

The source code should be maintained in a private GitHub repository.

### Estimated operating costs

| Service | Estimated cost |
|---|---|
| Xcode | Free |
| Apple frameworks | Free |
| GitHub private repository | Free |
| Local storage | Free |
| Backend infrastructure | Not required |
| OpenAI API | Usage-based |
| Apple Developer membership | Optional |

---

## 14. Risks and mitigations

| Risk | Mitigation |
|---|---|
| Incorrect PDF word detection | Test PDFKit coordinates and selection APIs early |
| Gesture conflicts | Separate tap detection from scrolling and long-press gestures |
| Bottom panel covers selected text | Adjust the visible PDF viewport and preserve selection visibility |
| Incorrect contextual definitions | Include surrounding text in AI requests |
| Inaccurate AI pronunciation | Allow correction of saved entries |
| Slow AI responses | Cache results and cancel outdated requests |
| API key exposure | Store credentials in Keychain |
| Data loss after uninstalling | Regularly export saved vocabulary and sentences |
| Scanned PDFs | Communicate limitations and add OCR later |

---

## 15. Definition of done

Reader version 1.0 is complete when the user can:

1. Import an English PDF.
2. Read it comfortably on an iPad.
3. Tap any reliably selectable word.
4. View its Chinese meaning, English definition, pronunciation, and example sentence in the bottom panel.
5. Listen to the word's pronunciation.
6. Select and translate a sentence.
7. Save vocabulary and translated sentences.
8. Search and manage saved content.
9. Export vocabulary and sentences as UTF-8 TXT files.
10. Close and reopen the application without losing saved data or reading progress.

The application must accomplish these tasks without requiring a dedicated backend server or user authentication.

---

## 16. Future enhancements

After version 1.0 is stable:

- OCR for scanned books.
- Built-in flashcards.
- Spaced repetition.
- Integration with the existing vocabulary application.
- Automatic highlighting of previously saved vocabulary.
- Grammar and sentence structure analysis.
- EPUB support.
- iCloud backup and synchronization.
- Offline dictionary support.
- Reading and vocabulary learning statistics.

These features should not delay completion of the initial version.

---

**Final design decision:** Reader will be a native, local-first iPad application with a draggable bottom dictionary and translation panel, context-aware AI language processing, persistent vocabulary storage, and plain-text export.